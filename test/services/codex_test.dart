import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/pages/setting/ai_setting/controller.dart';
import 'package:pilinarafuture/services/ai_chat/codex.dart';
import 'package:pilinarafuture/settings/ai_profiles.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

class _Server implements HttpClientAdapter {
  int polls = 0;
  int refreshes = 0;
  bool rejectOnce = true;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    ResponseBody json(Map<String, dynamic> data, [int status = 200]) =>
        ResponseBody.fromString(
          jsonEncode(data),
          status,
          headers: {
            'content-type': ['application/json'],
          },
        );
    final path = options.uri.path;
    if (options.uri.host == 'auth.openai.com') {
      expect(options.headers.containsKey('Authorization'), isFalse);
      if (path.endsWith('/usercode')) {
        return json({
          'device_auth_id': 'id',
          'user_code': 'CODE',
          'interval': '1',
        });
      }
      if (path.endsWith('/deviceauth/token')) {
        expect(options.data, {'device_auth_id': 'id', 'user_code': 'CODE'});
        if (polls++ == 0) return json({}, 403);
        return json({
          'authorization_code': 'grant',
          'code_verifier': 'verifier',
        });
      }
      expect(path, '/oauth/token');
      final form = Uri.splitQueryString(
        await utf8.decoder.bind(requestStream!).join(),
      );
      if (form['grant_type'] == 'refresh_token') {
        refreshes++;
        expect(form['refresh_token'], 'refresh');
        return json({'access_token': 'fresh', 'refresh_token': 'rotated'});
      }
      expect(form['code_verifier'], 'verifier');
      expect(form['code'], 'grant');
      final claims = base64Url.encode(
        utf8.encode(
          jsonEncode({
            'https://api.openai.com/auth': {'chatgpt_account_id': 'account'},
          }),
        ),
      );
      return json({
        'access_token': 'access',
        'refresh_token': 'refresh',
        'id_token': 'a.$claims.b',
      });
    }
    expect(options.uri.host, 'chatgpt.com');
    expect(options.followRedirects, isFalse);
    expect(options.headers['ChatGPT-Account-Id'], 'account');
    if (rejectOnce) {
      rejectOnce = false;
      expect(options.headers['Authorization'], 'Bearer access');
      return json({}, 401);
    }
    expect(options.headers['Authorization'], 'Bearer fresh');
    if (path.endsWith('/models')) {
      return json({
        'models': [
          {'slug': 'visible'},
          {'visibility': 'hide', 'slug': 'hidden'},
        ],
      });
    }
    expect(path, '/backend-api/codex/responses');
    expect(options.data['instructions'], '规则\n\n字幕');
    expect(options.data['store'], false);
    expect(options.data['input'], [
      {'role': 'user', 'content': '总结'},
    ]);
    expect(options.data['reasoning']['effort'], 'high');
    return ResponseBody.fromString(
      'data: {"type":"response.reasoning_summary_text.delta","delta":"思考"}\n\ndata: {"type":"response.output_text.delta","delta":"回答"}\n\ndata: {"type":"response.completed"}\n\n',
      200,
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Server server;
  late Codex codex;
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    server = _Server();
    codex = Codex(client: Dio()..httpClientAdapter = server);
  });
  test(
    'Codex configuration is reusable and leaves API keys untouched',
    () async {
      final temp = await Directory.systemTemp.createTemp('codex-profile-');
      Hive.init(temp.path);
      localBoxes.setting = await Hive.openBox('settings');
      addTearDown(() async {
        await Hive.close();
        await temp.delete(recursive: true);
      });
      const original = {
        'name': 'local',
        'url': 'https://example.org',
        'key': 'local-key',
      };
      await prefs.saveAiApiProfiles([original], 0);
      final settings = AiSettingController()..start();
      addTearDown(settings.dispose);
      settings.selectCodex();
      expect(settings.isCodex, isTrue);
      expect((prefs.aiProfiles.selected['key'] ?? ''), isEmpty);
      expect((prefs.aiProfiles.selected['url'] ?? ''), Codex.base);
      settings.selectProfile(0);
      expect((prefs.aiProfiles.selected['key'] ?? ''), 'local-key');
      settings.selectCodex();
      expect(prefs.aiProfiles.items, hasLength(2));
      await settings.deleteProfile();
      expect(prefs.aiProfiles.items.single, original);
    },
  );
  test(
    'device login, 401 refresh, models, summary stream and logout',
    () async {
      await codex.login(
        CancelToken(),
        expectAsync1((code) => expect(code, 'CODE')),
      );
      expect(await codex.signedIn(), isTrue);
      expect(await codex.models(), ['visible']);
      final parts = await codex
          .chat(
            [
              {'role': 'system', 'content': '规则'},
              {'role': 'system', 'content': '字幕'},
              {'role': 'user', 'content': '总结'},
            ],
            'visible',
            'high',
            CancelToken(),
          )
          .toList();
      expect(parts, [
        (content: '', reasoning: '思考'),
        (content: '回答', reasoning: ''),
      ]);
      expect(server.refreshes, 1);
      await codex.logout();
      expect(await codex.signedIn(), isFalse);
      await expectLater(codex.models(), throwsException);
    },
  );
  test('cancel before approval does not persist credentials', () async {
    final token = CancelToken();
    await expectLater(
      codex.login(token, (_) => token.cancel()),
      throwsA(isA<DioException>()),
    );
    expect(await codex.signedIn(), isFalse);
  });
}
