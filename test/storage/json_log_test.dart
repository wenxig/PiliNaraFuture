import 'dart:convert';
import 'dart:io';

import 'package:catcher_2/model/report.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/diagnostics/data/logs.dart';
import 'package:pilinarafuture/storage/json_log.dart';

void main() {
  late File file;
  late JsonLog log;
  setUp(() async {
    final directory = await Directory.systemTemp.createTemp('pili-json-log');
    file = File('${directory.path}/log');
    log = JsonLog(() async => file, maxBytes: 512, maxEntryBytes: 160);
    addTearDown(() => directory.delete(recursive: true));
  });

  test('reader, writer and clear use the same order', () async {
    expect(await log.read(), isEmpty);
    final first = log.append({'id': 1});
    final before = log.read();
    final clear = log.clear();
    final next = log.append({'id': 2});
    await log.flush();
    await Future.wait([first, clear, next]);
    expect(await before, ['{"id":1}']);
    expect(await log.read(), ['{"id":2}']);
  });

  test(
    'rotation keeps complete UTF-8 lines and preserves the newest reports',
    () async {
      await Future.wait([
        for (var i = 0; i < 60; i++) log.append({'id': i, 'message': '动态与弹幕'}),
      ]);
      expect(await file.length(), lessThanOrEqualTo(512));
      final entries = (await log.read()).map(jsonDecode).toList();
      expect(entries, hasLength(greaterThan(2)));
      expect(entries.last['id'], 59);
      for (final (index, entry) in entries.indexed) {
        expect(entry['id'], 60 - entries.length + index);
        expect(entry['message'], '动态与弹幕');
      }
      await log.append({'error': 'A' * 200});
      expect((await log.read()).last, isNot(contains('AAAA')));
    },
  );

  test('an interrupted UTF-8 write does not hide later entries', () async {
    await file.writeAsBytes([123, 0xe5]);
    await log.append({'id': 3});
    final lines = await log.read();
    expect(lines, hasLength(2));
    expect(lines.last, '{"id":3}');
  });

  test(
    'a failed store is retryable and the report schema is unchanged',
    () async {
      var failed = false;
      final handler = LocalReportHandler(
        JsonLog(() async {
          if (!failed) {
            failed = true;
            throw const FileSystemException();
          }
          return file;
        }),
      );
      final report = Report(
        'event',
        null,
        DateTime(2026),
        const {},
        const {},
        const {'count': 3},
        null,
      );
      expect(await handler.handle(report), isFalse);
      expect(await handler.handle(report), isTrue);
      final stored = Report.fromJson(
        jsonDecode((await log.read()).single) as Map<String, dynamic>,
      );
      expect(stored.error, 'event');
      expect(stored.customParameters, {'count': 3});
    },
  );
}
