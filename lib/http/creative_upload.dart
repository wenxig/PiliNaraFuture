import 'package:pilinarafuture/i18n/strings.dart';

import 'dart:convert';

import 'package:file_picker/file_picker.dart' show PlatformFile;
import 'package:pilinarafuture/http/upload_chunks.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:dio/dio.dart';
import 'package:pilinarafuture/http/bili_client.dart';

class UploadResult {
  const UploadResult({required this.ok, this.message, this.bvid, this.aid});
  final bool ok;
  final String? message;
  final String? bvid;
  final dynamic aid;
}

/// B 站 Web 投稿流程（自己的账号传自己的视频）。
///
/// preupload → init(uploads) → 分片 PUT → finish(parts) → add/v3 提交。
/// **独立 Dio**：不复用 Request.dio（避免 B 站拦截器与 WBI 签名影响
/// member.bilibili.com / upos CDN 的请求），只从当前账号取 Cookie 与 csrf。
/// 不伪造任何身份、不绕过任何审核或权限。
///
/// 0.2.2-beta 修复：新版 preupload（probe_version 20221109）**不再返回
/// `url` 字段**，改为 `endpoint` + `upos_uri` + `put_query` + `auth`。
/// 旧实现只读 `pd['url']`，于是把整个响应 dump 出来报
/// 「preupload 未返回地址」。现在两种响应都兼容，并按官方 UPOS 协议
/// 用 `https:{endpoint}/{upos_uri去upos://}?{put_query}` 拼上传地址。
abstract final class CreativeUpload {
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

  static Future<UploadResult> upload({
    required PlatformFile file,
    required String title,
    required int tid,
    required String desc,
    required String tag,
    required int copyright,
    String source = '',
    required void Function(double) onProgress,
  }) async {
    final account = activeAccounts.main;
    if (!account.isLogin) {
      return UploadResult(
        ok: false,
        message: tr('http.creative_upload.message_48144f96'),
      );
    }
    final cookies = await account.cookieJar.loadForRequest(
      Uri.https('member.bilibili.com', '/preupload'),
    );
    final cookie = cookies.map((c) => '${c.name}=${c.value}').join('; ');
    if (cookie.isEmpty) {
      return UploadResult(
        ok: false,
        message: tr('http.creative_upload.message_74f1c099'),
      );
    }
    final csrf = account.csrf;
    if (csrf.isEmpty) {
      return UploadResult(
        ok: false,
        message: tr('http.creative_upload.message_bac09e4d'),
      );
    }

    final fileName = file.name;
    final size = await file.length();
    if (size == null) {
      return UploadResult(
        ok: false,
        message: tr('http.creative_upload.message_3703e478'),
      );
    }
    if (size == 0) {
      return UploadResult(
        ok: false,
        message: tr('http.creative_upload.message_bf8962d5'),
      );
    }

    final dio = _dio();
    final common = <String, dynamic>{
      'User-Agent': _ua,
      'Referer': 'https://member.bilibili.com/platform/upload/video/frame',
      'Origin': 'https://member.bilibili.com',
    };

    try {
      // ① preupload
      final pre = await dio.get<dynamic>(
        'https://member.bilibili.com/preupload',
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
        options: Options(
          headers: {...common, 'Cookie': cookie},
          responseType: ResponseType.json,
        ),
      );
      final pd = _map(pre.data);
      if ((pre.statusCode ?? 0) >= 400) {
        return UploadResult(
          ok: false,
          message: 'preupload HTTP ${pre.statusCode}：${pd['message'] ?? ''}',
        );
      }
      final ok = pd['OK'];
      if (ok is num && ok.toInt() != 1) {
        return UploadResult(
          ok: false,
          message: tr('http.creative_upload.message_45ec70f2', [
            pd['message'] ?? 'OK=$ok',
          ]),
        );
      }

      final auth = (pd['auth'] ?? '').toString();
      if (auth.isEmpty) {
        return UploadResult(
          ok: false,
          message: tr('http.creative_upload.message_f30779ce'),
        );
      }
      final bases = _uploadBases(pd);
      if (bases.isEmpty) {
        return UploadResult(
          ok: false,
          message: tr('http.creative_upload.message_1a991f22', [
            pd['endpoint'] ?? '无',
            pd['upos_uri'] ?? '无',
            pd['url'] ?? '无',
          ]),
        );
      }
      final chunkSize = (pd['chunk_size'] as num?)?.toInt() ?? defaultChunkSize;
      final bizId = pd['biz_id'];
      final uposUri = (pd['upos_uri'] ?? '').toString();

      onProgress(0.02);

      // ② 初始化分片上传，拿 upload_id；多 CDN 线路逐个重试。
      String? uploadId;
      String? base;
      final initErrors = <String>[];
      for (final candidate in bases) {
        try {
          final init = await dio.post<dynamic>(
            '$candidate${_sep(candidate)}uploads&output=json',
            options: Options(
              headers: <String, dynamic>{...common, 'X-Upos-Auth': auth},
              responseType: ResponseType.json,
            ),
          );
          final idata = _map(init.data);
          final id = (idata['upload_id'] ?? '').toString();
          if ((init.statusCode ?? 0) < 400 && id.isNotEmpty) {
            uploadId = id;
            base = candidate;
            break;
          }
          initErrors.add(
            '${Uri.parse(candidate).host}: HTTP ${init.statusCode} '
            '${idata['message'] ?? '无 upload_id'}',
          );
        } catch (e) {
          initErrors.add('${Uri.parse(candidate).host}: $e');
        }
      }
      if (uploadId == null || base == null) {
        return UploadResult(
          ok: false,
          message: tr('http.creative_upload.message_263c0ead', [
            bases.length,
            initErrors.take(2).join('；'),
          ]),
        );
      }
      final sep = _sep(base);

      // ③ 分片 PUT（chunk 从 0 开始，partNumber 从 1 开始）
      if (chunkSize <= 0 || chunkSize > 64 * 1024 * 1024) {
        return UploadResult(
          ok: false,
          message: tr('http.creative_upload.message_d3ee18ec'),
        );
      }
      final chunks = (size / chunkSize).ceil();
      final parts = <Map<String, dynamic>>[];
      var i = 0;
      await for (final bytes in uploadChunks(
        file.readAsByteStream(),
        size: size,
        chunkSize: chunkSize,
      )) {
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
          options: Options(
            headers: <String, dynamic>{
              ...common,
              'X-Upos-Auth': auth,
              'Content-Type': 'application/octet-stream',
            },
            responseType: ResponseType.plain,
          ),
        );
        if ((resp.statusCode ?? 0) >= 400) {
          return UploadResult(
            ok: false,
            message: tr('http.creative_upload.message_c051dbfc', [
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
        onProgress(0.05 + 0.85 * (i + 1) / chunks);
        i++;
      }

      // ④ 合并分片
      final finishUrl =
          '$base$sep'
          'output=json&name=${Uri.encodeComponent(fileName)}'
          '&profile=${Uri.encodeComponent('ugcupos/bup')}'
          '&uploadId=${Uri.encodeComponent(uploadId)}'
          '&biz_id=${Uri.encodeComponent('$bizId')}';
      final finish = await dio.post<dynamic>(
        finishUrl,
        data: jsonEncode(<String, dynamic>{'parts': parts}),
        options: Options(
          headers: <String, dynamic>{
            ...common,
            'X-Upos-Auth': auth,
            'Content-Type': Headers.jsonContentType,
          },
          responseType: ResponseType.json,
        ),
      );
      final fd = _map(finish.data);
      if ((finish.statusCode ?? 0) >= 400 || fd['OK'].toString() != '1') {
        return UploadResult(
          ok: false,
          message: tr('http.creative_upload.message_b83d8961', [
            finish.statusCode,
            fd['message'] ?? fd['OK'] ?? '',
          ]),
        );
      }

      onProgress(0.94);

      // ⑤ 提交稿件
      final filename = uposUri.isNotEmpty
          ? uposUri.split('/').last.split('.').first
          : fileName.split('.').first;
      final videos = jsonEncode(<Map<String, dynamic>>[
        <String, dynamic>{
          'filename': filename,
          'title': title,
          'desc': '',
          'cid': bizId,
        },
      ]);
      final submit = await dio.post<dynamic>(
        'https://member.bilibili.com/x/vu/web/add/v3',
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
        options: Options(
          headers: {...common, 'Cookie': cookie},
          contentType: Headers.formUrlEncodedContentType,
          responseType: ResponseType.json,
        ),
      );
      final sd = _map(submit.data);
      final code = (sd['code'] as num?)?.toInt() ?? -1;
      if (code != 0) {
        return UploadResult(
          ok: false,
          message: tr('http.creative_upload.message_5151e8d3', [
            code,
            sd['message'] ?? submit.data,
          ]),
        );
      }
      final data = _map(sd['data']);
      onProgress(1.0);
      return UploadResult(
        ok: true,
        bvid: (data['bvid'] ?? '').toString(),
        aid: data['aid'],
        message: tr('http.creative_upload.message_9905a7bf'),
      );
    } catch (e) {
      return UploadResult(
        ok: false,
        message: tr('http.creative_upload.message_da33491a', [e]),
      );
    } finally {
      dio.close();
    }
  }
}
