// Build as a profile entry point. Production accounts and boxes are never opened.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show FramePhase;

import 'package:flutter/foundation.dart'
    show debugPrintSynchronously, kProfileMode;
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';

import 'fixtures.dart';
import 'reviews.dart';
import 'window.dart';

const _scene = String.fromEnvironment('BENCH_SCENE');
const _threads = bool.fromEnvironment('BENCH_THREADS');
const _bands = bool.fromEnvironment('BENCH_BANDS');
const _runs = int.fromEnvironment('BENCH_RUNS', defaultValue: 3);
const _duration = Duration(milliseconds: 1600);
const _distance = 6000.0;
const _width = 390.0;
final _viewport = GlobalKey();
late final Size _measuredSize;
const _height = 600.0;
final _body = ValueNotifier<Widget>(const SizedBox.shrink());
int _errors = 0;

int _networkAttempts = 0;

// The old scroll fixture could silently look up avatar decorations.
// A swallowed transport exception must invalidate the run, too.
Future<void> main() => HttpOverrides.runZoned(
  _run,
  createHttpClient: (_) {
    _networkAttempts++;
    throw StateError('Network access from an offline profile');
  },
);

Future<void> _run() async {
  try {
    await _runProfile();
  } catch (e, s) {
    debugPrintSynchronously('PNF_FAILURE $e\n$s');
    exit(1);
  }
}

Future<void> _runProfile() async {
  if (!kProfileMode) throw StateError('Use a profile build for measurements.');
  final binding = WidgetsFlutterBinding.ensureInitialized();
  await prepareBenchmarkWindow();
  final handler = FlutterError.onError;
  FlutterError.onError = (details) {
    _errors++;
    handler?.call(details);
  };
  await loadChineseStrings();
  final path = Platform.environment['PNF_BENCH_MODEL_DIR'];
  await openFixtureStorage(
    prepare: withReviewModels
        ? (sandbox) => prepareReviewModels(
            sandbox,
            files: path == null ? null : Directory(path),
          )
        : null,
  );
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            key: _viewport,
            width: _width,
            height: _height,
            child: ValueListenableBuilder(
              valueListenable: _body,
              builder: (_, body, _) => body,
            ),
          ),
        ),
      ),
    ),
  );
  await binding.endOfFrame;
  _measuredSize = _viewport.currentContext!.size!;
  if (_measuredSize.width < 320 || _measuredSize.height < _height) {
    throw StateError('Benchmark viewport too small: $_measuredSize');
  }
  debugPrintSynchronously('PNF_VIEWPORT $_measuredSize');
  final rows = <Map<String, Object?>>[];
  // One excluded warm-up for each widget tree. Reverse case order in even
  // passes so a consistently warm device does not favor the same last case.
  final workloads = [
    for (final scene in ScrollFixture.cases)
      if (_scene.isEmpty || scene.name == _scene) ...[
        (scene, false),
        if (_threads && scene == Scene.comments) (scene, true),
      ],
    if (_scene == 'bands' || _bands && _scene.isEmpty) (Scene.other, false),
  ];
  if (_runs <= 0 || workloads.isEmpty) throw ArgumentError('Empty profile');
  for (var run = 0; run <= _runs; run++) {
    final cases = run.isEven ? workloads.reversed : workloads;
    for (final (scene, previews) in cases) {
      final modes = (scene == Scene.home || scene == Scene.other) && run > 0
          ? [run.isOdd, run.isEven]
          : [true];
      for (final enabled in modes) {
        final row = await _measure(run, scene, enabled, previews);
        if (run == 0) continue;
        rows.add(row);
        // Keep this aggregate line within Android logcat's record limit.
        debugPrintSynchronously('PNF_SCROLL ${jsonEncode(row)}');
      }
    }
  }
  if (withReviewModels) await profileReviewBatches();
  await closeFixtureStorage();
  if (_networkAttempts != 0) throw StateError('Network access in profile');
  if (_errors != 0) throw StateError('Unexpected Flutter errors: $_errors');
  final out = Platform.environment['PNF_BENCH_OUTPUT'];
  if (out != null) File(out).writeAsStringSync(jsonEncode(rows));
  if (Platform.isAndroid) {
    // Some OEMs filter profile logs. Save only completed, sanitized rows in
    // the benchmark's own app cache. A previous run cannot satisfy this pid.
    final file = File('${Directory.systemTemp.path}/pnf-scroll-$pid.json');
    await file.writeAsString(jsonEncode(rows), flush: true);
  }
  debugPrintSynchronously('PNF_DONE ${rows.length}');
  await stdout.flush();
  exit(0);
}

Future<Map<String, Object?>> _measure(
  int run,
  Scene scene,
  bool enabled,
  bool previews,
) async {
  final fixture = ScrollFixture(scene, previews: previews);
  final binding = WidgetsBinding.instance;
  final view = binding.platformDispatcher.views.first;
  final hz = displayRefreshRate(binding.platformDispatcher);
  _body.value = fixture.body;
  await binding.endOfFrame;
  await binding.endOfFrame;
  final scroller = fixture.controller;
  if (_errors > 0 ||
      !scroller.hasClients ||
      scroller.position.maxScrollExtent < _distance) {
    throw StateError('Invalid fixture ${scene.name}');
  }

  final startRss = ProcessInfo.currentRss;
  final reference = _Reference();
  if (enabled) {
    appPerformance
      ..scene = scene
      ..start();
  } else {
    binding.addTimingsCallback(reference.receive);
  }
  final first = binding.platformDispatcher.frameData.frameNumber;
  final elapsed = Stopwatch()..start();
  for (final target in [_distance, 0.0]) {
    await scroller.animateTo(target, duration: _duration, curve: Curves.linear);
    if ((scroller.offset - target).abs() > .5) {
      throw StateError('Scroll interrupted');
    }
  }
  await binding.endOfFrame;
  elapsed.stop();
  final last = binding.platformDispatcher.frameData.frameNumber;
  final endRss = ProcessInfo.currentRss;
  final PerformanceReport? report;
  final FrameStats stats;
  if (enabled) {
    await appPerformance.stop();
    report = appPerformance.report!;
    stats = report.frameStats;
    if (report.operations.keys.any(
      (op) =>
          op == Operation.api ||
          op == Operation.resource ||
          op == Operation.grpc,
    )) {
      throw StateError('Transport activity during ${fixture.label}');
    }
    if (report.omittedFrames + report.unreportedFrames != 0) {
      throw StateError('Incomplete frame timings during ${fixture.label}');
    }
  } else {
    await reference.finish(last);
    binding.removeTimingsCallback(reference.receive);
    stats = reference.stats(first, last, scene, hz);
    report = null;
  }
  _body.value = const SizedBox.shrink();
  await binding.endOfFrame;
  fixture.dispose();
  if (_errors > 0 || stats.count == 0 || _networkAttempts != 0) {
    throw StateError('No valid samples for ${scene.name}');
  }
  if (_viewport.currentContext?.size != _measuredSize) {
    throw StateError('Benchmark viewport changed');
  }
  final row = <String, Object?>{
    'pass': run,
    'scene': fixture.label,
    'fixture': 2,
    'capture': enabled,
    if (scene == Scene.comments) 'reviewModels': fixtureVersion,
    'profile': kProfileMode,
    'system': Platform.operatingSystem,
    'dpr': view.devicePixelRatio,
    'viewport': [_measuredSize.width, _measuredSize.height],
    'distance': 2 * _distance,
    'durationUs': elapsed.elapsedMicroseconds,
    'frames': stats,
    'estimatedHz': report == null
        ? !hz.isFinite || hz <= 0
        : report.estimatedRefreshRates > 0,
    'lost': report == null
        ? null
        : report.omittedFrames + report.unreportedFrames,
    'startRss': startRss,
    'endRss': endRss,
    'afterDisposeRss': ProcessInfo.currentRss,
  };
  if (enabled) {
    final out = Platform.environment['PNF_BENCH_OUTPUT'];
    if (out != null && run > 0) {
      final dir = Directory('$out.traces')..createSync(recursive: true);
      File('${dir.path}/${fixture.label}-$run.json')
          .writeAsStringSync(jsonEncode(report));
    }
    appPerformance.clear();
  }
  return row;
}

/// The off run exposes just the engine batch callback. Match the same frame
/// range and summary math as the recording without running its per-frame code.
class _Reference {
  final frames = <FrameTiming>[];
  final done = Completer<void>();
  int? _last;
  void receive(List<FrameTiming> batch) {
    frames.addAll(batch);
    if (_last != null &&
        batch.isNotEmpty &&
        batch.last.frameNumber >= _last! &&
        !done.isCompleted) {
      done.complete();
    }
  }

  Future<void> finish(int last) async {
    _last = last;
    if (frames.isNotEmpty && frames.last.frameNumber >= last) return;
    await done.future.timeout(const Duration(milliseconds: 1250));
  }

  FrameStats stats(int first, int last, Scene scene, double hz) {
    final cadence = FrameCadence();
    return FrameStats([
      for (final t in frames)
        if (t.frameNumber > first && t.frameNumber <= last)
          FrameSample(
            number: t.frameNumber,
            scene: scene,
            atUs: 0,
            buildUs: t.buildDuration.inMicroseconds,
            rasterUs: t.rasterDuration.inMicroseconds,
            totalUs: t.totalSpan.inMicroseconds,
            hz: hz.isFinite && hz > 0 ? hz : 60,
            intervalUs: cadence.advance(
              t.frameNumber,
              scene,
              t.timestampInMicroseconds(FramePhase.vsyncStart),
            ),
          ),
    ]);
  }
}
