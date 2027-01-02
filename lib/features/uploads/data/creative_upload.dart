import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/uploads/application/session.dart';
import 'package:pilinarafuture/features/uploads/domain/submission.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/bili_client.dart';
import 'package:pilinarafuture/http/upload_chunks.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

typedef _Target = ({
  String auth,
  String base,
  String uploadId,
  int chunkSize,
  Object? bizId,
  String uposUri,
});

/// The member and UPOS requests require their own headers. The shared
/// transport still provides platform routing, proxy settings and metrics.
final class CreativeUpload {
  const CreativeUpload({this.createClient = _dio});
  final Dio Function() createClient;
  static const String _ua =
      'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36';

  static const int defaultChunkSize = 8 * 1024 * 1024;

  static Dio _dio() => createBiliClient(
    BaseOptions(
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(minutes: 10),
      sendTimeout: const Duration(minutes: 10),
      validateStatus: (s) => s != null && s < 500,
    ),
  );

  static Map<String, dynamic> _map(dynamic v) {
    if (v is Map) return Map<String, dynamic>.from(v);
    if (v is String) {
      try {
        final d = jsonDecode(v);
        if (d is Map) return Map<String, dynamic>.from(d);
      } catch (_) {}
    }
    return <String, dynamic>{};
  }

  /// 把 preupload 响应解析成一串候选上传地址（多 CDN 线路）。
  ///
  /// 老版：直接给 `url`（完整地址）。
  /// 新版：`endpoint` / `endpoints` / `cdn` + `upos_uri` + `put_query`。
  /// endpoint 可能是 `//host`、`/host`、`https://host` 或 URL 编码过的
  /// `%2F%2Fhost`，这里统一归一化成 `https://host`。
  static List<String> _uploadBases(Map<String, dynamic> pd) {
    final legacy = (pd['url'] ?? '').toString().trim();
    if (legacy.isNotEmpty) return <String>[legacy];

    var path = (pd['upos_uri'] ?? '').toString().trim();
    if (path.startsWith('upos://')) {
      path = path.substring('upos://'.length);
    }
    path = path.replaceFirst(RegExp(r'^/+'), '');
    if (path.isEmpty) return const <String>[];

    final putQuery = (pd['put_query'] ?? '').toString().trim();
    final hosts = <String>[];

    void addHost(String raw) {
      var s = raw.trim();
      if (s.isEmpty) return;
      if (s.contains('%2F') || s.contains('%2f')) {
        try {
          s = Uri.decodeComponent(s);
        } catch (_) {}
      }
      if (s.startsWith('//')) {
        s = 'https:$s';
      } else if (s.startsWith('/')) {
        s = 'https:/$s';
      } else if (!s.startsWith('http')) {
        s = 'https://$s';
      }
      s = s.replaceAll(RegExp(r'/+$'), '');
      if (!hosts.contains(s)) hosts.add(s);
    }

    addHost((pd['endpoint'] ?? '').toString());
    final eps = pd['endpoints'];
    if (eps is List) {
      for (final e in eps) {
        addHost(e.toString());
      }
    }
    addHost((pd['cdn'] ?? '').toString());

    return <String>[
      for (final h in hosts) '$h/$path${putQuery.isEmpty ? '' : '?$putQuery'}',
    ];
  }

  static String _sep(String base) => base.contains('?') ? '&' : '?';

  Future<UploadResult> upload(
    VideoSubmission input,
    Account account,
    UploadJob job,
  ) async {
    final file = input.file;
    if (!account.isLogin) {
      return UploadResult(
        .failed,
        message: tr('http.creative_upload.message_48144f96'),
      );
    }
    final cookies = await account.cookieJar.loadForRequest(
      Uri.parse(Api.preUpload),
    );
    job.check();
    final cookie = cookies.map((c) => '${c.name}=${c.value}').join('; ');
    if (cookie.isEmpty) {
      return UploadResult(
        .failed,
        message: tr('http.creative_upload.message_74f1c099'),
      );
    }
    final csrf = account.csrf;
    if (csrf.isEmpty) {
      return UploadResult(
        .failed,
        message: tr('http.creative_upload.message_bac09e4d'),
      );
    }

    final fileName = file.name;
    final size = await file.length();
    if (size == null) {
      return UploadResult(
        .failed,
        message: tr('http.creative_upload.message_3703e478'),
      );
    }
    if (size == 0) {
      return UploadResult(
        .failed,
        message: tr('http.creative_upload.message_bf8962d5'),
      );
    }

    job.check();
    final dio = createClient();
    try {
      final target = await _prepare(dio, cookie, job, fileName, size);
      await _transfer(dio, job, file, size, target);
      return await appPerformance.measure(
        Operation.videoSubmission,
        () => _submit(dio, job, input, target, csrf: csrf, cookie: cookie),
        classify: uploadOutcome,
      );
    } on Failure catch (error) {
      return UploadResult(.failed, message: error.errMsg);
    } finally {
      dio.close(force: true);
    }
  }

  static const _common = <String, dynamic>{
    'User-Agent': _ua,
    'Referer': 'https://member.bilibili.com/platform/upload/video/frame',
    'Origin': 'https://member.bilibili.com',
  };

  static Future<_Target> _prepare(
    Dio dio,
    String cookie,
    UploadJob job,
    String fileName,
    int size,
  ) async {
    final pre = await dio.get<dynamic>(
      Api.preUpload,
      queryParameters: <String, dynamic>{
        'name': fileName,
        'size': size,
        'r': 'upos',
        'profile': 'ugcupos/bup',
        'ssl': 1,
        'version': '2.10.4',
        'build': 2100400,
        'upcdn': 'bda2',
        'probe_version': 20221109,
      },
      cancelToken: job.token,
      options: Options(
        headers: {..._common, 'Cookie': cookie},
        responseType: ResponseType.json,
      ),
    );
    final pd = _map(pre.data);
    if ((pre.statusCode ?? 0) >= 400) {
      throw Failure(
        tr('http.creative_upload.message_45ec70f2', [
          'HTTP ${pre.statusCode}',
        ]),
      );
    }
    final ok = pd['OK'];
    if (ok is num && ok.toInt() != 1) {
      throw Failure(
        tr('http.creative_upload.message_45ec70f2', [
          pd['message'] ?? 'OK=$ok',
        ]),
      );
    }

    final auth = (pd['auth'] ?? '').toString();
    if (auth.isEmpty) {
      throw Failure(
        tr('http.creative_upload.message_f30779ce'),
      );
    }
    final bases = _uploadBases(pd);
    if (bases.isEmpty) {
      throw Failure(
        tr('http.creative_upload.message_1a991f22'),
      );
    }
    final chunkSize = (pd['chunk_size'] as num?)?.toInt() ?? defaultChunkSize;
    final bizId = pd['biz_id'];
    final uposUri = (pd['upos_uri'] ?? '').toString();
    if (chunkSize <= 0 || chunkSize > 64 * 1024 * 1024) {
      throw Failure(
        tr('http.creative_upload.message_d3ee18ec'),
      );
    }

    job.advance(.preparing, .02);
    final endpoint = await _init(dio, bases, auth, job);
    if (endpoint == null) {
      throw Failure(
        tr('http.creative_upload.message_263c0ead', [bases.length]),
      );
    }
    final (:base, :uploadId) = endpoint;

    return (
      base: base,
      uploadId: uploadId,
      auth: auth,
      chunkSize: chunkSize,
      bizId: bizId,
      uposUri: uposUri,
    );
  }

  static Future<void> _transfer(
    Dio dio,
    UploadJob job,
    VideoInput file,
    int size,
    _Target target,
  ) async {
    final (:base, :uploadId, :auth, :chunkSize, :bizId, uposUri: _) = target;
    final fileName = file.name;
    final sep = _sep(base);
    job.advance(.transferring, .05);
    final chunks = (size / chunkSize).ceil();
    final parts = <Map<String, dynamic>>[];
    var i = 0;
    await for (final bytes in uploadChunks(
      _source(file.open(), job),
      size: size,
      chunkSize: chunkSize,
    )) {
      job.check();
      final start = i * chunkSize;
      final end = start + bytes.length;
      final q =
          'partNumber=${i + 1}'
          '&uploadId=${Uri.encodeComponent(uploadId)}'
          '&chunk=$i&chunks=$chunks&size=${end - start}'
          '&start=$start&end=$end&total=$size';
      final resp = await dio.put<dynamic>(
        '$base$sep$q',
        data: bytes,
        onSendProgress: (sent, _) {
          if (job.acceptsProgress) {
            final fraction =
                .05 + .85 * (start + sent.clamp(0, bytes.length)) / size;
            job.advance(.transferring, (fraction * 1000).floor() / 1000);
          }
        },
        cancelToken: job.token,
        options: Options(
          headers: <String, dynamic>{
            ..._common,
            'X-Upos-Auth': auth,
            'Content-Type': 'application/octet-stream',
          },
          responseType: ResponseType.plain,
        ),
      );
      if ((resp.statusCode ?? 0) >= 400) {
        throw Failure(
          tr('http.creative_upload.message_c051dbfc', [
            i + 1,
            chunks,
            resp.statusCode,
          ]),
        );
      }
      String etag = 'etag';
      try {
        final hv = resp.headers.value('etag');
        if (hv != null && hv.isNotEmpty) etag = hv.replaceAll('"', '');
      } catch (_) {}
      parts.add(<String, dynamic>{'partNumber': i + 1, 'eTag': etag});
      job.advance(.transferring, 0.05 + 0.85 * end / size);
      i++;
    }

    job.advance(.assembling, .90);
    final finishUrl =
        '$base$sep'
        'output=json&name=${Uri.encodeComponent(fileName)}'
        '&profile=${Uri.encodeComponent('ugcupos/bup')}'
        '&uploadId=${Uri.encodeComponent(uploadId)}'
        '&biz_id=${Uri.encodeComponent('$bizId')}';
    final finish = await dio.post<dynamic>(
      finishUrl,
      data: jsonEncode(<String, dynamic>{'parts': parts}),
      cancelToken: job.token,
      options: Options(
        headers: <String, dynamic>{
          ..._common,
          'X-Upos-Auth': auth,
          'Content-Type': Headers.jsonContentType,
        },
        responseType: ResponseType.json,
      ),
    );
    final fd = _map(finish.data);
    if ((finish.statusCode ?? 0) >= 400 || fd['OK'].toString() != '1') {
      throw Failure(
        tr('http.creative_upload.message_b83d8961', [
          finish.statusCode,
          fd['message'] ?? fd['OK'] ?? '',
        ]),
      );
    }
  }

  static Future<UploadResult> _submit(
    Dio dio,
    UploadJob job,
    VideoSubmission input,
    _Target target, {
    required String csrf,
    required String cookie,
  }) async {
    final uposUri = target.uposUri;
    final bizId = target.bizId;
    final VideoSubmission(
      :file,
      :title,
      :tid,
      :desc,
      :tag,
      :copyright,
      :source,
    ) = input;
    try {
      final filename = uposUri.isNotEmpty
          ? uposUri.split('/').last.split('.').first
          : file.name.split('.').first;
      final videos = jsonEncode(<Map<String, dynamic>>[
        <String, dynamic>{
          'filename': filename,
          'title': title,
          'desc': '',
          'cid': bizId,
        },
      ]);
      job.advance(.submitting, .94);
      final submit = await dio.post<dynamic>(
        Api.submitVideo,
        queryParameters: <String, dynamic>{'csrf': csrf},
        data: <String, dynamic>{
          'copyright': copyright,
          'source': source,
          'title': title,
          'tid': tid,
          'tag': tag,
          'desc': desc,
          'cover': '',
          'videos': videos,
          'no_reprint': copyright == 1 ? 1 : 0,
        },
        cancelToken: job.token,
        options: Options(
          headers: {..._common, 'Cookie': cookie},
          contentType: Headers.formUrlEncodedContentType,
          responseType: ResponseType.json,
        ),
      );
      final sd = _map(submit.data);
      final code = (sd['code'] as num?)?.toInt();
      if (code == null) {
        return UploadResult(.uncertain, message: tr('upload.uncertain'));
      }
      if (code != 0) {
        return UploadResult(
          .failed,
          message: tr('http.creative_upload.message_5151e8d3', [
            code,
            sd['message'] ?? '',
          ]),
        );
      }
      final data = _map(sd['data']);

      return UploadResult(
        .accepted,
        bvid: (data['bvid'] ?? '').toString(),
        aid: data['aid'],
        message: tr('http.creative_upload.message_9905a7bf'),
      );
    } on DioException {
      return UploadResult(.uncertain, message: tr('upload.uncertain'));
    }
  }

  /// A failed initialisation may move to another server-provided CDN.
  /// Never retry the final submission after an ambiguous response.
  static Future<({String base, String uploadId})?> _init(
    Dio dio,
    List<String> bases,
    String auth,
    UploadJob job,
  ) async {
    for (final candidate in bases) {
      job.check();
      try {
        final init = await dio.post<dynamic>(
          '$candidate${_sep(candidate)}uploads&output=json',
          cancelToken: job.token,
          options: Options(
            headers: <String, dynamic>{..._common, 'X-Upos-Auth': auth},
            responseType: ResponseType.json,
          ),
        );
        final idata = _map(init.data);
        final id = (idata['upload_id'] ?? '').toString();
        if ((init.statusCode ?? 0) < 400 && id.isNotEmpty) {
          return (base: candidate, uploadId: id);
        }
      } on DioException {
        job.check();
      }
    }
    return null;
  }

  /// Cancel a pending file read too. Pausing for each PUT already gives
  /// backpressure, so a large video needs only one in-flight part.
  static Stream<Uint8List> _source(
    Stream<Uint8List> input,
    UploadJob job,
  ) async* {
    final iterator = StreamIterator(input);
    job.token.whenCancel.then((_) => iterator.cancel()).ignore();
    try {
      while (await iterator.moveNext()) {
        job.check();
        yield iterator.current;
      }
      job.check();
    } finally {
      await iterator.cancel();
    }
  }
}
