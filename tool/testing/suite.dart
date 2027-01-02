import 'dart:convert';
import 'dart:io';

final _safePath = RegExp(r'^[a-zA-Z0-9._/-]+$');

/// The pinned Flutter runner starts a separate engine per suite but does not
/// pass native asset mappings to those engines. Run real FFI suites with the
/// regular runner first. This also runs build hooks on a fresh checkout.
/// Disk-heavy storage tests can await hundreds of ordered native I/O events.
/// Keep them off the shared lightweight runner's queue.
List<List<String>> batches(List<String> paths) {
  final native = <String>[];
  final light = <String>[];
  // The SDK derives isolate names from file names and embeds paths in Dart
  // imports. Leave ambiguous names and unusual paths to the regular runner.
  final names = <String>{};
  final other = RegExp('[^a-zA-Z0-9]');
  for (final path in paths) {
    if (!_safePath.hasMatch(path) || !names.add(path.replaceAll(other, '_'))) {
      return [paths];
    }
    final useStandard =
        path.startsWith('test/storage/') ||
        path.startsWith('test/native/') ||
        path == 'test/features/replies/model_library_test.dart' ||
        path == 'test/features/replies/model_panel_test.dart' ||
        path == 'test/services/ai_reply_filter_test.dart' ||
        path == 'test/services/reply_acquittal_test.dart' ||
        path.startsWith('test/services/danmaku/');
    (useStandard ? native : light).add(path);
  }
  if (native.isEmpty || light.length < 2) return [paths];
  return [native, light];
}

/// Count actual test results, excluding suite loading and setup/teardown.
/// Never accept a missing suite or an interrupted runner as a green run.
final class SuiteReport {
  final paths = <String>{};
  int passed = 0;
  int skipped = 0;
  bool complete = false;

  void read(String line) {
    switch (jsonDecode(line)) {
      case {'type': 'suite', 'suite': {'path': String path}}:
        if (!paths.add(File(path).absolute.path)) {
          throw StateError('重复运行测试文件 $path');
        }
      case {'type': 'testDone', 'hidden': false, 'skipped': true}:
        skipped++;
      case {'type': 'testDone', 'hidden': false, 'result': 'success'}:
        passed++;
      case {'type': 'done', 'success': true}:
        complete = true;
    }
  }

  bool covers(List<String> expected) =>
      complete &&
      paths.length == expected.length &&
      expected.every((path) => paths.contains(File(path).absolute.path));
}

String _time(Stopwatch watch) =>
    '${(watch.elapsedMilliseconds / 1000).toStringAsFixed(1)} 秒';

Future<int> _test(String flutter, List<String> args) async {
  final child = await Process.start(
    flutter,
    ['test', ...args],
    mode: ProcessStartMode.inheritStdio,
  );
  return child.exitCode;
}

Future<void> main(List<String> args) async {
  final flutter = args.first;
  final flags = args.skip(1).toList();
  final version = File('.fvm/flutter_sdk/bin/cache/flutter.version.json');
  final entries = Directory('test')
      .listSync(recursive: true, followLinks: false);
  if (jsonDecode(version.readAsStringSync())['frameworkVersion'] != '3.50.2' ||
      !_safePath.hasMatch(Directory.current.path) ||
      entries.any((e) => e is Link)) {
    exitCode = await _test(flutter, flags);
    return;
  }
  final paths = entries
      .whereType<File>()
      .map((f) => f.path)
      .where((p) => p.endsWith('_test.dart'))
      .toList();
  final plan = batches(paths);
  if (plan.length == 1) {
    exitCode = await _test(flutter, flags);
    return;
  }
  final total = Stopwatch()..start();
  final out = Directory('.dart_tool').createTempSync('suite-');
  var passed = 0;
  var skipped = 0;
  try {
    for (final (index, group) in plan.indexed) {
      final label = index == 0 ? '原生依赖与存储' : '轻量引擎';
      stdout.writeln('[$label] ${group.length} 个测试文件');
      final watch = Stopwatch()..start();
      final file = File('${out.path}/$index.jsonl');
      final code = await _test(flutter, [
        ...flags,
        '--file-reporter=json:${file.path}',
        if (index != 0) '--experimental-faster-testing',
        ...group,
      ]);
      if (code != 0) {
        exitCode = code;
        if (code < 0 || code >= 128) return;
        continue;
      }
      final report = SuiteReport();
      for (final line in file.readAsLinesSync()) {
        report.read(line);
      }
      if (!report.covers(group)) {
        stderr.writeln('[$label] 测试报告不完整，请使用 --standard 重新检查。');
        exitCode = 1;
        continue;
      }
      passed += report.passed;
      skipped += report.skipped;
      stdout.writeln('[$label] ${_time(watch)}');
    }
    if (exitCode == 0) {
      stdout.writeln(
        '共 ${paths.length} 个文件，通过 $passed 项，跳过 $skipped 项，用时 ${_time(total)}',
      );
    }
  } finally {
    out.deleteSync(recursive: true);
  }
}
