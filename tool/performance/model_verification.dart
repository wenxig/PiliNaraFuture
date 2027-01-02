// Compare the cost of checking release files in the local model directory.
// The profile entry point only reads the five pinned files. It never writes
// to the store, downloads a model or includes any weights in the app.
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:anti_deepseek/anti_deepseek.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/observability/performance.dart';

import 'model_files.dart';
import 'window.dart';

// ModelStore.verify at 9ed41adc8, including both the length check and the
// round trip to a worker isolate. Keep this independent of production changes.
Future<bool> _original(File file, ModelBlob blob) async {
  try {
    if (await file.length() != blob.size) return false;
    final digest = await Isolate.run(() => _hash(file.path));
    return digest == blob.sha256;
  } on PathNotFoundException {
    return false;
  }
}

Future<String> _hash(String filename) async =>
    (await sha256.bind(File(filename).openRead()).first).toString();

Future<bool> _native(File file, ModelBlob blob) =>
    verifyReviewFile(file.path, blob.size, blob.sha256);

Future<void> main() async {
  try {
    if (!kProfileMode || !withReviewModels) {
      throw StateError('Expected an opt-in model profile');
    }
    WidgetsFlutterBinding.ensureInitialized();
    if (Platform.isAndroid) await prepareBenchmarkWindow();
    runApp(const SizedBox.shrink());
    final directory = Platform.environment['PILI_MODEL_TEST_DIR'];
    final files = await pinnedModelFiles(
      files: directory == null ? null : Directory(directory),
    );
    final rows = <Map<String, Object>>[];
    for (final entry in files.entries) {
      final result = await measureVerification(entry.value, entry.key);
      rows.add(result);
      debugPrintSynchronously('PNF_VERIFY ${jsonEncode(result)}');
    }
    if (Platform.isAndroid) {
      final result = File('${Directory.systemTemp.path}/pnf-verify-$pid.json');
      await result.writeAsString(jsonEncode(rows), flush: true);
    }
    debugPrintSynchronously('PNF_VERIFY_DONE');
    await stdout.flush();
    exit(0);
  } catch (error) {
    debugPrintSynchronously('PNF_VERIFY_FAILURE ${error.runtimeType}');
    await stdout.flush();
    exit(1);
  }
}

/// One untimed warmup per backend, then alternate which runs first on each
/// pass. Derive samples from the same clock used by the in-app report.
Future<Map<String, Object>> measureVerification(
  File file,
  ModelBlob blob, {
  int passes = 12,
}) async {
  RangeError.checkValueInInterval(passes, 2, 24);
  if (passes.isOdd) throw ArgumentError('Use an even number of passes');
  const methods = {'dart': _original, 'rust': _native};
  for (final verify in methods.values) {
    if (!await verify(file, blob)) throw StateError('Invalid fixture');
  }
  final sequence = <String>[];
  final keys = methods.keys.toList();
  final monitor = PerformanceMonitor()
    ..scene = Scene.settings
    ..start();
  try {
    for (var pass = 0; pass < passes; pass++) {
      for (final key in pass.isEven ? keys : keys.reversed) {
        sequence.add(key);
        final result = await monitor.measure(
          Operation.modelVerify,
          () => methods[key]!(file, blob),
          classify: (ok) => ok ? .success : .failed,
        );
        if (!result) throw StateError('Verification changed');
      }
    }
  } finally {
    await monitor.stop();
    monitor.dispose();
  }
  final report = monitor.report!;
  if (report.omittedSpans != 0 ||
      report.spans.length != sequence.length ||
      report.spans.any(
        (s) =>
            s.operation != Operation.modelVerify ||
            s.outcome != Outcome.success,
      )) {
    throw StateError('Incomplete measurements');
  }
  return {
    'system': Platform.operatingSystem,
    'asset': blob.asset.name,
    'bytes': blob.size,
    'order': 'ABBA',
    for (final key in keys)
      '${key}Us': [
        for (final (index, span) in report.spans.indexed)
          if (sequence[index] == key) span.durationUs,
      ],
  };
}
