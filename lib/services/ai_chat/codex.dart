import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:synchronized/synchronized.dart';

import 'package:pilinarafuture/http/network_proxy.dart';

class Codex {
  Codex({Dio? client})
    : _client =
          client ??
          createApiClient(
            BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 30),
              followRedirects: false,
            ),
          );

  static final instance = Codex();
  static const base = 'https://chatgpt.com/backend-api/codex';
  static const _auth = 'https://auth.openai.com';
  static const _device = '$_auth/api/accounts/deviceauth';
  static const _clientId = 'app_EMoamEEZ73f0CkXaXp7hrann';
  static const _storage = FlutterSecureStorage(
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  static const _key = 'ai.codex.session';
  final Dio _client;
  final _lock = Lock();

  static bool matches(Map<String, String> profile) =>
      profile['provider'] == 'codex';

  Future<bool> signedIn() => _storage.containsKey(key: _key);
  Future<void> logout() => _lock.synchronized(() => _storage.delete(key: _key));

  Future<void> login(CancelToken cancel, void Function(String) showCode) async {
    final response = await _client.post<Map<String, dynamic>>(
      '$_device/usercode',
      data: {'client_id': _clientId},
      cancelToken: cancel,
    );
    final data = response.data!;
    final code = (data['user_code'] ?? data['usercode']) as String;
    final id = data['device_auth_id'] as String;
    final seconds = int.tryParse('${data['interval']}') ?? 5;
    final interval = Duration(seconds: seconds > 0 ? seconds : 5);
    showCode(code);
    final elapsed = Stopwatch()..start();
    const limit = Duration(minutes: 15);
    while (elapsed.elapsed < limit) {
      final result = await _client.post<dynamic>(
        '$_device/token',
        data: {'device_auth_id': id, 'user_code': code},
        cancelToken: cancel,
        options: Options(
          validateStatus: (s) => s == 200 || s == 403 || s == 404,
        ),
      );
      if (result.statusCode == 200) {
        final grant = result.data as Map<String, dynamic>;
        final session = await _exchange({
          'grant_type': 'authorization_code',
          'code': grant['authorization_code'] as String,
          'code_verifier': grant['code_verifier'] as String,
          'redirect_uri': '$_auth/deviceauth/callback',
        }, cancel: cancel);
        await _lock.synchronized(() async {
          if (!cancel.isCancelled) {
            await _storage.write(key: _key, value: jsonEncode(session));
          }
        });
        return;
      }
      await Future.any([Future<void>.delayed(interval), cancel.whenCancel]);
      if (cancel.isCancelled) return;
    }
    throw Exception('设备码已过期，请重新登录');
  }

  static Map<String, dynamic> _claims(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return const {};
    return jsonDecode(
      utf8.decode(base64Url.decode(base64Url.normalize(parts[1]))),
    ) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> _exchange(
    Map<String, String> fields, {
    CancelToken? cancel,
    Map<String, dynamic>? previous,
  }) async {
    final result = await _client.post<Map<String, dynamic>>(
      '$_auth/oauth/token',
      data: {'client_id': _clientId, ...fields},
      cancelToken: cancel,
      options: Options(contentType: Headers.formUrlEncodedContentType),
    );
    final data = result.data!;
    final access = data['access_token'] as String;
    final refresh = (data['refresh_token'] ?? previous?['refresh']) as String;
    final claims = _claims(access);
    const auth = 'https://api.openai.com/auth';
    final account =
        claims[auth]?['chatgpt_account_id'] ??
        _claims(
          data['id_token'] as String? ?? '',
        )[auth]?['chatgpt_account_id'] ??
        previous?['account'];
    if (access.isEmpty ||
        refresh.isEmpty ||
        account is! String ||
        account.isEmpty) {
      throw const FormatException('Codex 登录信息不完整');
    }
    return {
      'access': access,
      'refresh': refresh,
      'account': account,
      'expires':
          claims['exp'] ??
          DateTime.now().millisecondsSinceEpoch ~/ 1000 +
              (data['expires_in'] as int? ?? 3600),
    };
  }

  // Refresh tokens rotate. Recheck storage under the lock for concurrent requests.
  Future<Map<String, dynamic>> _session({String? rejected}) =>
      _lock.synchronized(() async {
        final raw = await _storage.read(key: _key);
        if (raw == null) throw Exception('请在 AI 视频总结设置中登录 Codex');
        final current = jsonDecode(raw) as Map<String, dynamic>;
        if (current['access'] != rejected &&
            (current['expires'] as int) >
                DateTime.now().millisecondsSinceEpoch ~/ 1000 + 60) {
          return current;
        }
        try {
          final next = await _exchange({
            'grant_type': 'refresh_token',
            'refresh_token': current['refresh'] as String,
          }, previous: current);
          await _storage.write(key: _key, value: jsonEncode(next));
          return next;
        } on DioException catch (e) {
          if ([400, 401, 403].contains(e.response?.statusCode)) {
            await _storage.delete(key: _key);
            throw Exception('Codex 登录已失效，请重新登录');
          }
          throw Exception('Codex 刷新登录失败，请检查网络');
        }
      });

  Future<Response<T>> _request<T>(
    String path, {
    Map<String, dynamic>? body,
    CancelToken? cancel,
  }) async {
    var session = await _session();
    for (var attempt = 0; ; attempt++) {
      try {
        return await _client.request<T>(
          '$base/$path',
          data: body,
          cancelToken: cancel,
          options: Options(
            method: body == null ? 'GET' : 'POST',
            followRedirects: false,
            responseType: body == null
                ? ResponseType.json
                : ResponseType.stream,
            receiveTimeout: body == null
                ? const Duration(seconds: 30)
                : const Duration(minutes: 10),
            headers: {
              'Authorization': 'Bearer ${session['access']}',
              'ChatGPT-Account-Id': session['account'],
              'originator': 'pilinarafuture',
              if (body != null) 'Accept': 'text/event-stream',
            },
          ),
        );
      } on DioException catch (e) {
        if (e.response?.statusCode != 401 || attempt != 0) rethrow;
        final data = e.response?.data;
        if (data is ResponseBody) await data.stream.listen(null).cancel();
        session = await _session(rejected: session['access'] as String?);
      }
    }
  }

  Future<List<String>> models() async {
    final response = await _request<Map<String, dynamic>>(
      'models?client_version=0.120.0',
    );
    return [
      for (final m in response.data!['models'] as List)
        if (m['visibility'] != 'hide' && m['slug'] is String)
          m['slug'] as String,
    ];
  }

  Stream<({String content, String reasoning})> chat(
    List<Map<String, String>> messages,
    String model,
    String? effort,
    CancelToken cancel,
  ) async* {
    final response = await _request<ResponseBody>(
      'responses',
      cancel: cancel,
      body: {
        'model': model,
        'stream': true,
        'store': false,
        'instructions': messages
            .where((m) => m['role'] == 'system')
            .map((m) => m['content'])
            .join('\n\n'),
        'input': [
          for (final m in messages)
            if (m['role'] != 'system') m,
        ],
        if (effort != null && !const {'', 'default', 'auto'}.contains(effort))
          'reasoning': {'effort': effort, 'summary': 'auto'},
      },
    );
    await for (final line
        in response.data!.stream
            .cast<List<int>>()
            .transform(utf8.decoder)
            .transform(const LineSplitter())) {
      if (cancel.isCancelled) return;
      if (!line.startsWith('data:')) continue;
      final data = line.substring(5).trim();
      if (data.isEmpty || data == '[DONE]') continue;
      final event = jsonDecode(data) as Map<String, dynamic>;
      switch (event['type']) {
        case 'response.output_text.delta':
        case 'response.refusal.delta':
          yield (content: event['delta'] as String, reasoning: '');
        case 'response.reasoning_summary_text.delta':
          yield (content: '', reasoning: event['delta'] as String);
        case 'response.completed':
          return;
        case 'error':
        case 'response.failed':
        case 'response.incomplete':
          throw Exception(
            event['response']?['error']?['message'] ??
                event['message'] ??
                'Codex 未能完成回答',
          );
      }
    }
    if (!cancel.isCancelled) throw Exception('Codex 响应中断，请重试');
  }
}
