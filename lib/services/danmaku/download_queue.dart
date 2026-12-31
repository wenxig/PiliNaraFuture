import 'package:pilinarafuture/http/transport/codec.dart';
import 'package:pilinarafuture/http/api.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:pilinarafuture/http/bili_client.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart'
    hide Response;
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/retry_interceptor.dart';
import 'package:pilinarafuture/services/danmaku/archive.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/utils/path_utils.dart';

class ArchiveFailure implements Exception {
  const ArchiveFailure(this.code, this.message, [this.retryAfter]);
  final int code;
  final String message;
  final Duration? retryAfter;
  bool get limited => const {-352, -412, -509, 412, 429}.contains(code);
  @override
  String toString() => message;
}

List<int> archivePayload(Response response, {bool cdn = false}) {
  final status = response.statusCode ?? 0;
  if (status != 200) {
    final retry = response.headers.value('retry-after');
    Duration? delay;
    if (retry != null) {
      final seconds = int.tryParse(retry);
      if (seconds != null) {
        delay = Duration(seconds: seconds);
      } else {
        try {
          delay = HttpDate.parse(retry).difference(DateTime.now());
        } on FormatException {
          /* use backoff */
        }
      }
    }
    throw ArchiveFailure(status, '请求失败（HTTP $status）', delay);
  }
  final raw = response.data;
  final type = response.headers.value('content-type')?.toLowerCase() ?? '';
  if (raw is! List<int>) throw const FormatException('弹幕响应格式错误');
  // 主客户端关闭了自动解压，Dio 的 bytes 模式也会跳过 responseDecoder。
  // CDN 使用默认客户端，浏览器传输层同样已经解压。
  final data = cdn || kIsWeb
      ? raw
      : WireCodec.bytes(raw, response.headers.map);
  if (type.contains('json') || (data.isNotEmpty && data.first == 123)) {
    final json = jsonDecode(utf8.decode(data));
    throw ArchiveFailure(
      json['code'] as int? ?? -1,
      json['message']?.toString() ?? '历史弹幕请求失败',
    );
  }
  if (!type.contains('octet-stream') && !type.contains('protobuf')) {
    throw const FormatException('需要 protobuf 弹幕响应');
  }
  return data;
}

class DanmakuDownloadQueue extends ChangeNotifier {
  static DanmakuDownloadQueue? _instance;
  static DanmakuDownloadQueue? get instance => _instance;
  static final Future<void> ready = _initialize();

  static Future<void> _initialize() async {
    await initializeArchiveDatabase();
    final queue = _instance = DanmakuDownloadQueue(
      DanmakuArchive(
        kIsWeb
            ? '/danmaku.sqlite'
            : p.join(appSupportDirPath, 'danmaku.sqlite'),
      ),
      fetch: _get,
      isLoggedIn: () => activeAccounts.main.isLogin,
    );
    if (queue.isLoggedIn()) {
      queue.resumeAfterLogin();
    } else {
      unawaited(queue.start());
    }
  }

  DanmakuDownloadQueue(
    this.archive, {
    required this.fetch,
    required this.isLoggedIn,
    this.now = DateTime.now,
    this.sleep = Future<void>.delayed,
  });
  final DanmakuArchive archive;
  final Future<List<int>> Function(
    String path, {
    Map<String, dynamic>? query,
    bool cdn,
  })
  fetch;
  final bool Function() isLoggedIn;
  final DateTime Function() now;
  final Future<void> Function(Duration) sleep;
  final archiveRevision = ValueNotifier<int?>(null);
  void _refreshArchive(int cid) {
    archiveRevision.value = null;
    archiveRevision.value = cid;
  }

  static final _cdn = createResourceClient(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  bool _running = false;
  int? activeCid;
  int _epoch = 0;
  int get until =>
      archive.db.select('SELECT until_ms FROM scheduler').first['until_ms']
          as int;
  List<Map<String, Object?>> get entries =>
      archive.db.select('SELECT * FROM tasks ORDER BY title,part,cid');
  String get today => beijingDate(now());

  void enqueue(int cid, String title, String part) {
    archive.enqueue(cid, title, part, today);
    notifyListeners();
    start();
  }

  void collectSegment(int cid, List<DanmakuElem> items) {
    if (items.isEmpty ||
        archive.db.select(
          "SELECT 1 FROM tasks WHERE cid=? AND state IN ('queued','login')",
          [cid],
        ).isEmpty) {
      return;
    }
    if (archive.ingest(cid, items) > 0) {
      _refreshArchive(cid);
      notifyListeners();
    }
  }

  void resumeAfterLogin() {
    archive.db.execute(
      "UPDATE tasks SET state='queued',failures=0,error='' WHERE state='login'",
    );
    notifyListeners();
    start();
  }

  void change(int cid, String state) {
    if (activeCid == cid) _epoch++;
    archive.db.execute(
      "UPDATE tasks SET state=?,error='',failures=0 WHERE cid=?",
      [state, cid],
    );
    notifyListeners();
    start();
  }

  void update(int cid) {
    archive.update(cid, today);
    notifyListeners();
    start();
  }

  void remove(int cid) {
    if (activeCid == cid) _epoch++;
    archive.db.execute('DELETE FROM tasks WHERE cid=?', [cid]);
    _refreshArchive(cid);
    notifyListeners();
  }

  static Future<List<int>> _get(
    String path, {
    Map<String, dynamic>? query,
    bool cdn = false,
  }) async {
    final options = Options(
      responseType: ResponseType.bytes,
      validateStatus: (_) => true,
      extra: cdn
          ? null
          : {
              'account': activeAccounts.main,
              RetryInterceptor.skipTransportRetry: true,
            },
    );
    final response = cdn
        ? await _cdn.get(path, options: options)
        : await biliHttp.get(path, options: options, queryParameters: query);
    return archivePayload(response, cdn: cdn);
  }

  Future<void> start() async {
    if (_running) return;
    _running = true;
    try {
      while (true) {
        final tasks = archive.db.select(
          "SELECT * FROM tasks WHERE state='queued' ORDER BY updated,cid LIMIT 1",
        );
        if (tasks.isEmpty) break;
        final wait = until - now().millisecondsSinceEpoch;
        if (wait > 0) {
          await sleep(
            Duration(milliseconds: wait.clamp(1, 30000)),
          );
          continue;
        }
        final task = tasks.first;
        final cid = task['cid'] as int;
        final epoch = _epoch;
        activeCid = cid;
        notifyListeners();
        var delay = const Duration(seconds: 2);
        try {
          if (!isLoggedIn()) throw const ArchiveFailure(-101, '等待登录');
          if (task['manifest'] == 0) {
            final bytes = await fetch(
              Api.danmakuView,
              query: {'type': 1, 'oid': cid},
            );
            final manifest = DmWebViewReply.fromBuffer(bytes);
            if (epoch != _epoch) continue;
            archive.transaction(() {
              for (final raw in manifest.specialDms) {
                final url = Uri.parse(
                  raw.startsWith('//') ? 'https:$raw' : raw,
                );
                if (!url.host.endsWith('.hdslb.com') ||
                    !{'http', 'https'}.contains(url.scheme)) {
                  throw const FormatException('无效的专包地址');
                }
                archive.db.execute(
                  'INSERT OR IGNORE INTO packs(cid,url) VALUES(?,?)',
                  [cid, url.replace(scheme: 'https').toString()],
                );
              }
              archive.db.execute(
                'UPDATE tasks SET manifest=1,failures=0 WHERE cid=?',
                [cid],
              );
            });
          } else {
            final packs = archive.db.select(
              'SELECT url FROM packs WHERE cid=? AND done=0 LIMIT 1',
              [cid],
            );
            final url = packs.firstOrNull?['url'] as String?;
            final day = task['cursor'] as String;
            final bytes = url == null
                ? await fetch(
                    Api.danmakuSnapshot,
                    query: {'type': 1, 'oid': cid, 'date': day},
                  )
                : await fetch(url, cdn: true);
            if (epoch != _epoch) continue;
            archive.ingest(
              cid,
              decodeSnapshot(bytes),
              day: url == null ? day : null,
              pack: url,
            );
            _refreshArchive(cid);
          }
        } catch (e) {
          final failures = (task['failures'] as int) + 1;
          if (e is ArchiveFailure && e.limited) {
            final fallback = Duration(
              seconds: 30 * (1 << failures.clamp(0, 6)),
            );
            final server = e.retryAfter;
            delay = server == null
                ? fallback
                : server > delay
                ? server
                : delay;
          } else if (failures < 3) {
            delay = Duration(seconds: 2 * failures);
          }
          if (epoch == _epoch) {
            final state = e is ArchiveFailure && e.code == -101
                ? 'login'
                : failures >= 3
                ? 'failed'
                : 'queued';
            archive.db.execute(
              'UPDATE tasks SET state=?,error=?,failures=? WHERE cid=?',
              [state, e.toString(), failures, cid],
            );
          }
        } finally {
          archive.db.execute('UPDATE scheduler SET until_ms=?', [
            now().add(delay).millisecondsSinceEpoch,
          ]);
          activeCid = null;
          notifyListeners();
        }
      }
    } finally {
      _running = false;
    }
  }
}
