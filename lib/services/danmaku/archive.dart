import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqlite3/common.dart';

import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';
import 'package:pilinarafuture/observability/performance.dart';

import 'package:pilinarafuture/services/danmaku/archive_database_native.dart'
    if (dart.library.js_interop) 'package:pilinarafuture/services/danmaku/archive_database_web.dart';

export 'package:pilinarafuture/services/danmaku/archive_database_native.dart'
    if (dart.library.js_interop) 'package:pilinarafuture/services/danmaku/archive_database_web.dart'
    show initializeArchiveDatabase;

String beijingDate(DateTime instant) => instant
    .toUtc()
    .add(const Duration(hours: 8))
    .toIso8601String()
    .substring(0, 10);

String previousDay(String day) =>
    DateTime.parse('${day}T00:00:00Z')
        .subtract(const Duration(days: 1))
        .toIso8601String()
        .substring(0, 10);

String nextHistoryDay(String day, Iterable<DanmakuElem> items) {
  int? earliest;
  for (final item in items) {
    final seconds = item.ctime.toInt();
    if ((item.attr & 1) == 0 &&
        seconds >= 1230768000 &&
        seconds < 253402214400 &&
        (earliest == null || seconds < earliest)) {
      earliest = seconds;
    }
  }
  if (earliest != null) {
    final next = beijingDate(
      DateTime.fromMillisecondsSinceEpoch(earliest * 1000, isUtc: true),
    );
    if (next.compareTo(day) < 0) return next;
  }
  return previousDay(day);
}

List<DanmakuElem> decodeSnapshot(List<int> bytes) {
  final reply = DmSegMobileReply.fromBuffer(bytes);
  if (reply.state != 0 ||
      (bytes.isNotEmpty && reply.elems.isEmpty && !reply.hasState())) {
    throw const FormatException('历史弹幕快照无效');
  }
  return reply.elems;
}

class DanmakuArchive {
  DanmakuArchive(this.path) : db = openArchiveDatabase(path) {
    db
      ..execute('PRAGMA auto_vacuum=FULL')
      ..execute('PRAGMA journal_mode=WAL')
      ..execute('PRAGMA foreign_keys=ON')
      ..execute('''
      CREATE TABLE IF NOT EXISTS tasks(
        cid INTEGER PRIMARY KEY, title TEXT NOT NULL, part TEXT NOT NULL,
        state TEXT NOT NULL, cursor TEXT NOT NULL, floor TEXT NOT NULL,
        started TEXT NOT NULL, covered TEXT, visited TEXT, updated INTEGER DEFAULT 0,
        count INTEGER DEFAULT 0, bytes INTEGER DEFAULT 0, failures INTEGER DEFAULT 0,
        error TEXT DEFAULT '', manifest INTEGER DEFAULT 0);
      CREATE TABLE IF NOT EXISTS items(
        cid INTEGER REFERENCES tasks ON DELETE CASCADE, id TEXT, progress INTEGER,
        data BLOB NOT NULL, PRIMARY KEY(cid,id)) WITHOUT ROWID;
      CREATE INDEX IF NOT EXISTS item_time ON items(cid,progress,id);
      CREATE TABLE IF NOT EXISTS pack_items(
        cid INTEGER, url TEXT, id TEXT, PRIMARY KEY(cid,url,id),
        FOREIGN KEY(cid,id) REFERENCES items(cid,id) ON DELETE CASCADE) WITHOUT ROWID;
      CREATE TABLE IF NOT EXISTS long_cues(
        cid INTEGER, id TEXT, end_ms INTEGER, PRIMARY KEY(cid,id),
        FOREIGN KEY(cid,id) REFERENCES items(cid,id) ON DELETE CASCADE) WITHOUT ROWID;
      CREATE INDEX IF NOT EXISTS long_cue_end ON long_cues(cid,end_ms);
      CREATE TABLE IF NOT EXISTS packs(
        cid INTEGER REFERENCES tasks ON DELETE CASCADE, url TEXT, done INTEGER DEFAULT 0,
        PRIMARY KEY(cid,url)) WITHOUT ROWID;
      CREATE TABLE IF NOT EXISTS scheduler(until_ms INTEGER);
      INSERT INTO scheduler SELECT 0 WHERE NOT EXISTS(SELECT 1 FROM scheduler);
    ''');
  }
  DanmakuArchive._worker(this.path) : db = openArchiveDatabase(path) {
    db.execute('PRAGMA foreign_keys=ON');
  }

  final String path;
  final CommonDatabase db;

  // Native files use WAL. A worker opens its own handle and never captures
  // the foreground connection. Only the queue may dispatch writes.
  bool get _sharedFile => !kIsWeb && path.isNotEmpty && path != ':memory:';

  Future<void> remove(int cid) {
    final source = path;
    return appPerformance.measure(Operation.archiveWrite, () async {
      if (!_sharedFile) {
        _remove(cid);
        return;
      }
      await _removeArchive(source, cid);
    });
  }

  void _remove(int cid) {
    transaction(() {
      // The composite key is (cid,url,id). A cascade from every single item
      // would scan all remaining URLs for that cid for each deleted id.
      db
        ..execute('DELETE FROM pack_items WHERE cid=?', [cid])
        ..execute('DELETE FROM tasks WHERE cid=?', [cid]);
    });
  }

  Future<int> saveSnapshot(
    int cid,
    List<int> bytes, {
    String? day,
    String? pack,
  }) {
    final source = path;
    return appPerformance.measure(Operation.archiveWrite, () async {
      if (!_sharedFile) {
        return ingest(cid, decodeSnapshot(bytes), day: day, pack: pack);
      }
      return _saveSnapshot(source, cid, bytes, day, pack);
    });
  }

  Future<int> saveSegment(int cid, List<DanmakuElem> records) {
    final source = path;
    return appPerformance.measure(Operation.archiveWrite, () async {
      if (!_sharedFile) return ingest(cid, records);
      return _saveSegment(source, cid, records);
    });
  }

  Future<List<DanmakuElem>> readWindow(int cid, int start, int end) {
    final source = path;
    return appPerformance.measure(Operation.archiveRead, () async {
      if (!_sharedFile) return window(cid, start, end);
      // Avoid spinning up a worker for videos that were never archived.
      if (db.select('SELECT 1 FROM tasks WHERE cid=?', [cid]).isEmpty) {
        return <DanmakuElem>[];
      }
      return _readWindow(source, cid, start, end);
    });
  }

  void transaction(void Function() action) {
    db.execute('BEGIN IMMEDIATE');
    try {
      action();
      db.execute('COMMIT');
    } catch (_) {
      db.execute('ROLLBACK');
      rethrow;
    }
  }

  void enqueue(int cid, String title, String part, String today) {
    db
      ..execute(
        "INSERT OR IGNORE INTO tasks(cid,title,part,state,cursor,floor,started) VALUES(?,?,?,'queued',?,'2009-01-01',?)",
        [cid, title, part, today, today],
      )
      ..execute(
        "UPDATE tasks SET state='queued',error='',failures=0 WHERE cid=? AND state='cancelled'",
        [cid],
      );
  }

  void update(int cid, String today) {
    final rows = db.select(
      "SELECT covered FROM tasks WHERE cid=? AND state='done'",
      [cid],
    );
    if (rows.isEmpty) return;
    transaction(() {
      db.execute(
        "UPDATE tasks SET state='queued',cursor=?,floor=?,started=?,manifest=0,failures=0,error='' WHERE cid=?",
        [today, previousDay(rows.first['covered'] as String), today, cid],
      );
    });
  }

  int ingest(int cid, List<DanmakuElem> items, {String? day, String? pack}) {
    var count = 0;
    transaction(() {
      final insert = db.prepare('INSERT OR IGNORE INTO items VALUES(?,?,?,?)');
      var bytes = 0;
      try {
        for (final e in items) {
          final id = danmakuId(e);
          if (id.isEmpty) throw const FormatException('弹幕缺少 ID');
          final blob = e.writeToBuffer();
          insert.execute([cid, id, e.progress, blob]);
          final added = db.updatedRows != 0;
          if (pack != null) {
            db.execute('INSERT OR IGNORE INTO pack_items VALUES(?,?,?)', [
              cid,
              pack,
              id,
            ]);
          }
          if (added && e.mode == 7) {
            try {
              final args = jsonDecode(e.content);
              if (args is List && args.length > 3) {
                final duration = double.tryParse(args[3].toString());
                if (duration != null &&
                    duration.isFinite &&
                    duration > 30 &&
                    duration < 1e9) {
                  db.execute('INSERT OR IGNORE INTO long_cues VALUES(?,?,?)', [
                    cid,
                    id,
                    e.progress + (duration * 1000).ceil(),
                  ]);
                }
              }
            } on FormatException {
              /* retain the original payload */
            }
          }
          if (added) {
            count++;
            bytes += blob.length;
          }
        }
      } finally {
        insert.close();
      }
      if (count > 0 || day != null || pack != null) {
        db.execute(
          'UPDATE tasks SET count=count+?,bytes=bytes+?,updated=? WHERE cid=?',
          [count, bytes, DateTime.now().millisecondsSinceEpoch, cid],
        );
      }
      if (day != null || pack != null) {
        db.execute("UPDATE tasks SET failures=0,error='' WHERE cid=?", [cid]);
      }
      if (pack != null) {
        db.execute('UPDATE packs SET done=1 WHERE cid=? AND url=?', [
          cid,
          pack,
        ]);
      }
      if (day != null) {
        final next = nextHistoryDay(day, items);
        final floor =
            db.select('SELECT floor FROM tasks WHERE cid=?', [
                  cid,
                ]).first['floor']
                as String;
        final done = items.isEmpty || next.compareTo(floor) < 0;
        db.execute(
          "UPDATE tasks SET cursor=?,visited=?,state=?,covered=CASE WHEN ? THEN started ELSE covered END WHERE cid=?",
          [next, day, done ? 'done' : 'queued', done ? 1 : 0, cid],
        );
      }
    });
    return count;
  }

  List<DanmakuElem> window(int cid, int start, int end) =>
      _window(db, cid, start, end);

  static List<DanmakuElem> _window(
    CommonDatabase db,
    int cid,
    int start,
    int end,
  ) => db
      .select(
        '''SELECT data FROM items WHERE cid=? AND progress>=? AND progress<?
        UNION ALL SELECT i.data FROM long_cues l JOIN items i USING(cid,id)
        WHERE l.cid=? AND l.end_ms>? AND i.progress<?''',
        [cid, start, end, cid, start, start],
      )
      .map((r) => DanmakuElem.fromBuffer(r['data'] as List<int>))
      .toList();

  (int, List<int>) xmlBytes(int cid) {
    if (db.select('SELECT 1 FROM tasks WHERE cid=?', [cid]).isEmpty) {
      throw StateError('归档已删除');
    }
    final rows = db.select(
      'SELECT id,data FROM items WHERE cid=? ORDER BY progress,id',
      [cid],
    );
    final xml = StringBuffer(
      '<?xml version="1.0" encoding="UTF-8"?><i><chatid>$cid</chatid>\n',
    );
    for (final row in rows) {
      xml.write(
        _xmlItem(DanmakuElem.fromBuffer(row['data'] as List<int>), row['id']),
      );
    }
    return (rows.length, utf8.encode((xml..write('</i>')).toString()));
  }

  Future<int> exportXml(int cid, String target) {
    final source = path;
    return Isolate.run(() => _writeXml(source, cid, target));
  }
}

// Separate entry points keep Isolate.run's closure context small and sendable.
Future<void> _removeArchive(String source, int cid) => Isolate.run(() {
  final worker = DanmakuArchive._worker(source);
  try {
    worker._remove(cid);
  } finally {
    worker.db.close();
  }
}, debugName: 'danmaku-remove');

Future<List<DanmakuElem>> _readWindow(
  String source,
  int cid,
  int start,
  int end,
) => Isolate.run(() {
  final db = openArchiveDatabase(source, readOnly: true);
  try {
    return DanmakuArchive._window(db, cid, start, end);
  } finally {
    db.close();
  }
}, debugName: 'danmaku-window');

Future<int> _saveSnapshot(
  String source,
  int cid,
  List<int> bytes,
  String? day,
  String? pack,
) => Isolate.run(
  () => _save(source, cid, decodeSnapshot(bytes), day, pack),
  debugName: 'danmaku-history',
);

Future<int> _saveSegment(String source, int cid, List<DanmakuElem> records) =>
    Isolate.run(
      () => _save(source, cid, records, null, null),
      debugName: 'danmaku-segment',
    );

int _save(
  String source,
  int cid,
  List<DanmakuElem> records,
  String? day,
  String? pack,
) {
  final worker = DanmakuArchive._worker(source);
  try {
    return worker.ingest(cid, records, day: day, pack: pack);
  } finally {
    worker.db.close();
  }
}

// One read transaction pins the same WAL snapshot for the entire export.
Future<int> _writeXml(String path, int cid, String target) async {
  final db = openArchiveDatabase(path, readOnly: true);
  RandomAccessFile? output;
  var count = 0;
  try {
    db.execute('BEGIN');
    if (db.select('SELECT 1 FROM tasks WHERE cid=?', [cid]).isEmpty) {
      throw StateError('归档已删除');
    }
    output = await File(target).open(mode: FileMode.write);
    final stmt = db.prepare(
      'SELECT id,data FROM items WHERE cid=? ORDER BY progress,id',
    );
    try {
      final buffer = StringBuffer(
        '<?xml version="1.0" encoding="UTF-8"?><i><chatid>$cid</chatid>\n',
      );
      final rows = stmt.selectCursor([cid]);
      while (rows.moveNext()) {
        final row = rows.current;
        final e = DanmakuElem.fromBuffer(row['data'] as List<int>);
        buffer.write(_xmlItem(e, row['id']));
        count++;
        if (buffer.length >= 65536) {
          await output.writeString(buffer.toString());
          buffer.clear();
        }
      }
      await output.writeString('${buffer.toString()}</i>');
    } finally {
      stmt.close();
    }
    return count;
  } finally {
    db.close();
    await output?.close();
  }
}

final _illegal = RegExp(
  r'[^\u0009\u000A\u000D\u0020-\uD7FF\uE000-\uFFFD\u{10000}-\u{10FFFF}]',
  unicode: true,
);
String _escape(String s) => const HtmlEscape()
    .convert(s.replaceAll(_illegal, ''))
    .replaceAll('\r', '&#13;');

String _xmlItem(DanmakuElem e, Object? id) {
  final p = [
    (e.progress / 1000).toStringAsFixed(3),
    e.mode,
    e.fontsize,
    e.color,
    e.ctime,
    e.pool,
    e.midHash,
    id,
  ].join(',');
  return '<d p="${_escape(p)}">${_escape(e.content)}</d>\n';
}
