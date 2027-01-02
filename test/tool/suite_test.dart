import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/testing/suite.dart';

void main() {
  const database = 'test/services/danmaku/archive_test.dart';
  const native = 'test/native/library_test.dart';
  const filters = [
    'test/features/replies/model_library_test.dart',
    'test/features/replies/model_panel_test.dart',
    'test/services/ai_reply_filter_test.dart',
    'test/services/reply_acquittal_test.dart',
  ];
  const storage = 'test/storage/json_log_test.dart';
  const a = 'test/features/player/icon_test.dart';
  const b = 'test/thread_ripper/pacing_test.dart';

  test(
    'native hooks run first and every discovered suite stays in one group',
    () {
      expect(batches([a, database, b, native, storage, ...filters]), [
        [database, native, storage, ...filters],
        [a, b],
      ]);
      for (final paths in [
        [a, b],
        [database, a],
        [database, a, b, 'test/space in path_test.dart'],
        [database, b, 'test/a-b_test.dart', 'test/a_b_test.dart'],
      ]) {
        expect(batches(paths), [paths]);
      }
    },
  );

  test('a partial or interrupted batch cannot pass the full run', () {
    final report = SuiteReport();
    void add(Map<String, Object?> data) => report.read(jsonEncode(data));
    void suite(String path) => add({
      'type': 'suite',
      'suite': {'path': path},
    });
    suite(a);
    add({'type': 'testDone', 'hidden': true, 'result': 'success'});
    add({
      'type': 'testDone',
      'hidden': false,
      'skipped': true,
      'result': 'success',
    });
    add({
      'type': 'testDone',
      'hidden': false,
      'skipped': false,
      'result': 'success',
    });
    add({'type': 'done', 'success': null});
    expect(report.passed, 1);
    expect(report.skipped, 1);
    expect(report.covers([a]), isFalse);
    add({'type': 'done', 'success': true});
    expect(report.covers([a]), isTrue);
    expect(report.covers([b]), isFalse);
    expect(report.covers([a, b]), isFalse);
    expect(() => suite(a), throwsStateError);
  });
}
