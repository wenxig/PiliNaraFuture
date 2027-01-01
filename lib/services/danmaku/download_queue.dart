import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:synchronized/synchronized.dart';

import 'package:pilinarafuture/features/danmaku/domain/archive_request.dart';
import 'package:pilinarafuture/features/danmaku/domain/catalog.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/services/danmaku/archive.dart';

class DanmakuDownloadQueue extends ChangeNotifier {
  DanmakuDownloadQueue(
    this.archive, {
    required this.fetch,
    required this.isLoggedIn,
    this.accountRevision,
    this.now = DateTime.now,
    this.sleep,
    this.cancel,
  });
  final DanmakuArchive archive;
  final Future<List<int>> Function(ArchiveRequest) fetch;
  final void Function()? cancel;
  final bool Function() isLoggedIn;
  final int Function()? accountRevision;
  // SQLite allows readers during WAL writes, but a second writer may block
  // or fail. Queue small foreground edits with bulk writes, including close.
  final _writes = Lock();
  final DateTime Function() now;
  final Future<void> Function(Duration)? sleep;
  final archiveRevision = ValueNotifier<int?>(null);
  void _refreshArchive(int cid) {
    archiveRevision.value = null;
    archiveRevision.value = cid;
  }

  Completer<void>? _active;
  Future<void>? _closing;
  Timer? _timer;
  Completer<void>? _delay;
  int? activeCid;
  int _epoch = 0;
  int get until =>
      archive.db.select('SELECT until_ms FROM scheduler').first['until_ms']
          as int;
  List<Map<String, Object?>> get entries =>
      archive.db.select('SELECT * FROM tasks ORDER BY title,part,cid');
  ArchiveCatalog catalog({int? focus}) => ArchiveCatalog(
    entries,
    active: activeCid,
    nextRequest: DateTime.fromMillisecondsSinceEpoch(until),
    focus: focus,
  );
  String get today => beijingDate(now());

  Future<void> _edit(
    FutureOr<void> Function() change, {
    bool run = true,
  }) async {
    if (_closing != null) return;
    await _writes.synchronized(change);
    if (_closing != null) return;
    notifyListeners();
    if (run) unawaited(start());
  }

  Future<void> enqueue(int cid, String title, String part) =>
      _edit(() => archive.enqueue(cid, title, part, today));

  Future<void> collectSegment(int cid, List<DanmakuElem> items) async {
    if (_closing != null || items.isEmpty) return;
    final owner = accountRevision?.call();
    final count = await _writes.synchronized<int>(() {
      if (owner != accountRevision?.call() ||
          archive.db.select(
            "SELECT 1 FROM tasks WHERE cid=? AND state IN ('queued','login')",
            [cid],
          ).isEmpty) {
        return 0;
      }
      return archive.saveSegment(cid, items);
    });
    if (count > 0 && _closing == null) {
      _refreshArchive(cid);
      notifyListeners();
    }
  }

  Future<void> resumeAfterLogin() => _edit(
    () => archive.db.execute(
      "UPDATE tasks SET state='queued',failures=0,error='' WHERE state='login'",
    ),
  );

  Future<void> change(int cid, ArchiveState state) {
    if (activeCid == cid) _epoch++;
    return _edit(
      () => archive.db.execute(
        "UPDATE tasks SET state=?,error='',failures=0 WHERE cid=?",
        [state.name, cid],
      ),
    );
  }

  Future<void> update(int cid) => _edit(() => archive.update(cid, today));

  int? _removing;
  Future<void> remove(int cid) {
    if (activeCid == cid) _epoch++;
    return _edit(() async {
      if (activeCid == cid) _epoch++;
      _removing = cid;
      try {
        await archive.remove(cid);
        if (_closing == null) _refreshArchive(cid);
      } finally {
        _removing = null;
      }
    }, run: false);
  }

  Future<void> _sleep(Duration duration) {
    if (sleep case final wait?) return wait(duration);
    final delay = _delay = Completer<void>();
    _timer = Timer(duration, _wake);
    return delay.future;
  }

  void _wake() {
    _timer?.cancel();
    _timer = null;
    _delay?.complete();
    _delay = null;
  }

  /// Invalidate the current request before cancelling it. A late reply must
  /// neither move a cursor nor consume the retry budget of a queued task.
  Future<void> close() {
    if (_closing case final pending?) return pending;
    final done = Completer<void>();
    _closing = done.future;
    done.complete(_shutdown());
    return done.future;
  }

  Future<void> _shutdown() async {
    _epoch++;
    _wake();
    try {
      cancel?.call();
    } finally {
      await _active?.future;
      await _writes.synchronized(archive.db.close);
      archiveRevision.dispose();
      dispose();
    }
  }

  Future<void> start() async {
    if (_closing != null) return;
    if (_active case final work?) return work.future;
    final active = _active = Completer<void>();
    try {
      while (_closing == null) {
        final tasks = archive.db.select(
          "SELECT * FROM tasks WHERE state='queued' ORDER BY updated,cid LIMIT 1",
        );
        if (tasks.isEmpty) break;
        final wait = until - now().millisecondsSinceEpoch;
        if (wait > 0) {
          await _sleep(
            Duration(milliseconds: wait.clamp(1, 30000)),
          );
          continue;
        }
        final task = tasks.first;
        final cid = task['cid'] as int;
        // A WAL reader can still see the task during the delete transaction.
        if (cid == _removing) {
          await _writes.synchronized(() {});
          continue;
        }
        final epoch = _epoch;
        final owner = accountRevision?.call();
        bool current() => epoch == _epoch && owner == accountRevision?.call();
        activeCid = cid;
        notifyListeners();
        var delay = const Duration(seconds: 2);
        try {
          if (!current()) continue;
          if (!isLoggedIn()) throw const ArchiveFailure(-101, '等待登录');
          if (task['manifest'] == 0) {
            final bytes = await fetch(ArchiveManifest(cid));
            if (!current()) continue;
            final manifest = DmWebViewReply.fromBuffer(bytes);
            await _writes.synchronized(() {
              if (!current()) return;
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
            });
          } else {
            final packs = archive.db.select(
              'SELECT url FROM packs WHERE cid=? AND done=0 LIMIT 1',
              [cid],
            );
            final url = packs.firstOrNull?['url'] as String?;
            final day = task['cursor'] as String;
            final bytes = await fetch(
              url == null ? ArchiveSnapshot(cid, day) : ArchivePack(cid, url),
            );
            if (!current()) continue;
            final count = await _writes.synchronized<int>(() {
              if (!current()) return 0;
              return archive.saveSnapshot(
                cid,
                bytes,
                day: url == null ? day : null,
                pack: url,
              );
            });
            if (count > 0 && _closing == null) _refreshArchive(cid);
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
          await _writes.synchronized(() {
            if (!current()) return;
            final state = e is ArchiveFailure && e.code == -101
                ? 'login'
                : failures >= 3
                ? 'failed'
                : 'queued';
            archive.db.execute(
              'UPDATE tasks SET state=?,error=?,failures=? WHERE cid=?',
              [state, e.toString(), failures, cid],
            );
          });
        } finally {
          await _writes.synchronized(
            () => archive.db.execute('UPDATE scheduler SET until_ms=?', [
              now().add(delay).millisecondsSinceEpoch,
            ]),
          );
          activeCid = null;
          if (_closing == null) notifyListeners();
        }
      }
    } finally {
      _active = null;
      active.complete();
    }
  }
}
