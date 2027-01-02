// Run the profile executable with DM_BENCH_DIR, DM_RENDERER and DM_SAMPLE.
// The fixture directory contains segment-*.pb and the matching local video.mp4.
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:canvas_danmaku/base_danmaku_painter.dart';
import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'package:pilinarafuture/features/danmaku/rendering/scene.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';
import 'package:pilinarafuture/observability/performance.dart' as perf;
import 'package:pilinarafuture/plugin/pl_player/models/audio_output_type.dart';
import 'package:pilinarafuture/plugin/pl_player/models/hwdec_type.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/output.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    show PlaybackCommands;

import 'performance/video_corpus.dart';
import 'performance/video_workload.dart';
import 'performance/window.dart';

const options = DanmakuOption(
  fontSize: 15,
  strokeWidth: 1.5,
  massiveMode: true,
  duration: 10,
);
final _body = ValueNotifier<Widget>(const SizedBox.shrink());
int _errors = 0;

void _error(Object error) {
  _errors++;
  if (_errors == 1) {
    debugPrintSynchronously('Video profile exception ${error.runtimeType}');
  }
}

typedef ClipMeasurement = ({
  Map<String, Object?> data,
  Future<void> Function() release,
});

Future<void> main() => runVideo();

Future<void> runVideo({VideoSchedule? schedule}) async {
  try {
    await HttpOverrides.runZoned(
      () => _run(schedule),
      createHttpClient: (_) {
        _errors++;
        throw StateError('Network access from an offline video profile');
      },
    );
    await stdout.flush();
    exit(0);
  } catch (e) {
    debugPrintSynchronously('PNF_VIDEO_FAILURE ${e.runtimeType}');
    if (Platform.isMacOS || Platform.isLinux || Platform.isWindows) {
      stderr.writeln(e);
    }
    await stdout.flush();
    exit(1);
  }
}

Future<void> _run(VideoSchedule? schedule) async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) => _error(details.exception);
  PlatformDispatcher.instance.onError = (e, stack) {
    _error(e);
    return true;
  };
  await prepareBenchmarkWindow();
  MediaKit.ensureInitialized();
  final run = await VideoWorkload.open(schedule: schedule);
  var index = 0;
  try {
    runApp(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ValueListenableBuilder(
          valueListenable: _body,
          builder: (_, child, _) => child,
        ),
      ),
    );
    await binding.endOfFrame;
    for (var round = 0; round < run.rounds; round++) {
      final order = round.isEven ? run.samples : run.samples.reversed;
      for (final sample in order) {
        final before = ProcessInfo.currentRss;
        final result = Completer<ClipMeasurement>();
        final key = GlobalKey<_BenchState>();
        _body.value = Bench(run, sample, result, key: key);
        const limit = Duration(seconds: 65);
        final measured = await result.future.timeout(
          limit,
          onTimeout: () {
            final snapshot = key.currentState?.snapshot ?? 'not-mounted';
            debugPrintSynchronously(
              'PNF_VIDEO_STALL sample=$sample clip=${index + 1} '
              'lifecycle=${binding.lifecycleState?.name} '
              'framesEnabled=${binding.framesEnabled} $snapshot',
            );
            throw TimeoutException('Video clip did not finish', limit);
          },
        );
        _body.value = const SizedBox.shrink();
        await binding.endOfFrame;
        await measured.release();
        perf.appPerformance.clear();
        if (run.pauseMs > 0) {
          await Future<void>.delayed(Duration(milliseconds: run.pauseMs));
        }
        final disposedRss = ProcessInfo.currentRss;
        final settle =
            (index + 1) % run.samples.length == 0 &&
            settleAfterPass(
              round + 1,
              every: run.settleEvery,
              total: run.rounds,
            );
        if (settle) {
          await Future<void>.delayed(
            const Duration(milliseconds: videoSettleMs),
          );
        }
        if (_errors > 0) {
          throw StateError('Unexpected Flutter errors: $_errors');
        }
        await run.save(++index, sample, {
          ...measured.data,
          'pass': round + 1,
          'system': Platform.operatingSystem,
          'pauseMs': run.pauseMs,
          'fixture': 2,
          'startRss': before,
          'afterDisposeRss': disposedRss,
          if (run.settleEvery > 0) ...{
            'settleEvery': run.settleEvery,
            'settleMs': videoSettleMs,
            if (settle) 'settledRss': ProcessInfo.currentRss,
          },
        });
      }
    }
  } finally {
    await run.close();
  }
  if (_errors > 0) {
    throw StateError('Errors while releasing offline video');
  }
  debugPrintSynchronously('PNF_VIDEO_DONE $index');
}

class Bench extends StatefulWidget {
  const Bench(this.run, this.sample, this.result, {super.key});
  final VideoWorkload run;
  final String sample;
  final Completer<ClipMeasurement> result;
  @override
  State<Bench> createState() => _BenchState();
}

class _BenchState extends State<Bench> with SingleTickerProviderStateMixin {
  String get sample => widget.sample;
  String get renderer => widget.run.renderer;
  bool get baseline => renderer == 'baseline';
  int get leadMs => widget.run.leadMs;
  static const _software = bool.fromEnvironment('DM_SOFTWARE_DECODE');
  Directory get directory => widget.run.directory;
  late final Player player;
  VideoController? video;
  late final scene = FullDanmakuScene(
    options,
    atlasScale: renderer == 'atlas' ? View.of(context).devicePixelRatio : 0,
  );
  final clock = ValueNotifier(-1);
  DanmakuController<String>? controller;
  late final ticker = createTicker(_tick);
  late final List<DanmakuElem> items;
  final labels = <int, String>{};
  final _seekPaint = Stopwatch();
  int? _seekOffset, _seekCommandUs, _seekPositionUs;

  final drawn = <String, Set<String>>{};
  final calls = <String, int>{}, paintFrames = <String, Set<int>>{};
  final rss = <String, int>{};
  var start = 0, cursor = 0, leg = 0, ready = false;
  String phase = '';
  Duration? _lastTick;
  String _step = 'mount';
  String get snapshot {
    final current = video == null ? null : player.state;
    return 'step=$_step phase=$phase leg=$leg '
        'tickMs=${_lastTick?.inMilliseconds} '
        'ticksMuted=${ticker.muted} frame=$frame painted=${labels.length} '
        'positionMs=${current?.position.inMilliseconds} observedMs=$lastMedia '
        'playing=${current?.playing} buffering=${current?.buffering} '
        'completed=${current?.completed} '
        'width=${current?.width} height=${current?.height}';
  }

  final perFrame = <String, Map<int, int>>{};
  final lastDrawFrame = <String, int>{};
  int get frame => PlatformDispatcher.instance.frameData.frameNumber;
  void observe(String id) {
    if (!ready || phase.isEmpty) return;
    final number = frame;
    if (lastDrawFrame[id] != number) {
      lastDrawFrame[id] = number;
      final counts = perFrame.putIfAbsent(phase, () => {});
      counts[number] = (counts[number] ?? 0) + 1;
    }
    (drawn[phase] ??= <String>{}).add(id);
    calls[phase] = (calls[phase] ?? 0) + 1;
    (paintFrames[phase] ??= <int>{}).add(frame);
  }

  @override
  void initState() {
    super.initState();
    BaseDanmakuPainter.benchmarkDraw = (item) =>
        observe(item.content.extra as String);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_guard(_start));
    });
  }

  Future<void> _guard(Future<void> Function() task) async {
    try {
      await task();
    } catch (e, stack) {
      if (mounted && !widget.result.isCompleted) {
        widget.result.completeError(e, stack);
      }
    }
  }

  @override
  void dispose() {
    BaseDanmakuPainter.benchmarkDraw = null;
    ticker.dispose();
    clock.dispose();
    scene.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    _step = 'parse';
    perf.appPerformance
      ..scene = perf.Scene.video
      ..start();
    final pool = <String, DanmakuElem>{};
    for (final f in widget.run.segments) {
      for (final e in DmSegMobileReply.fromBuffer(f.readAsBytesSync()).elems) {
        pool[danmakuId(e)] = e;
      }
    }
    final sorted = pool.values.where((e) => e.mode >= 1 && e.mode <= 3).toList()
      ..sort((a, b) => a.progress.compareTo(b.progress));
    final count = int.parse(sample.split('-').last);
    if (count < 1000) throw ArgumentError('同屏基线为 1000 条');
    start = 30000;
    if (sample.startsWith('real-')) {
      if (count > sorted.length) {
        throw StateError('真实滚动弹幕仅有 ${sorted.length} 条');
      }
      items = [
        for (final e in sorted.take(count))
          DanmakuElem.fromBuffer(e.writeToBuffer())..progress = start,
      ];
    } else {
      items = [
        for (var i = 0; i < count; i++)
          DanmakuElem(
            idStr: 'burst-$i',
            progress: start,
            mode: 1,
            fontsize: 25,
            color: 0xffffff,
            content: sample.startsWith('repeat') ? '弹幕测试' : '弹幕测试 $i',
          ),
      ];
    }
    _step = 'create';
    if (Platform.isAndroid) {
      // Match the native player's Android defaults. The emulator's codec
      // can fail to deliver a frame. Compare both builds in the same mode.
      player = await Player.create(
        configuration: videoPlayerConfiguration(
          videoSync: 'display-resample',
          autosync: '30',
          androidAudioOutput: AudioOutput.defaultValue,
        ),
      );
      video = await attachVideoOutput(
        player,
        decoder: _software ? null : HwDecType.kHwdec,
      );
    } else {
      player = await Player.create();
      video = await VideoController.create(player);
    }
    setState(() {});
    _step = 'open';
    await player.setVolume(0);
    await perf.appPerformance.measure(perf.Operation.firstPicture, () async {
      await player.openMedia(
        Media(
          '${directory.path}/video.mp4',
          start: Duration(milliseconds: start - leadMs - 1000),
        ),
      );
      _step = 'firstFrame';
      await video!.waitUntilFirstFrameRendered.timeout(
        const Duration(seconds: 8),
      );
    });
    _step = 'play';
    ready = true;
    ticker.start();
  }

  bool indexed = false;
  void _tick(Duration elapsed) {
    _lastTick = elapsed;
    if (!ready) return;
    final ms = player.state.position.inMilliseconds;
    final dt = ms - start;
    if (dt < -leadMs || dt > 15000) return;
    if (leg == 0 && dt >= 4200) {
      ready = false;
      unawaited(_guard(_seek));
      return;
    }
    if (leg == 1 && dt >= 3200) {
      ready = false;
      ticker.stop();
      unawaited(_guard(_finish));
      return;
    }
    phase = dt < 0
        ? 'preload'
        : leg == 1
        ? 'seek'
        : dt < 1200
        ? 'cold'
        : 'steady';
    // The engine publishes the current frame number after transient callbacks
    // (including this ticker). Read it only once this frame has been painted.
    final label = phase;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      labels[frame] = label;
      if (_seekPaint.isRunning &&
          label == 'seek' &&
          perFrame[label]?[frame] == items.length) {
        _seekPaint.stop();
      }
    });
    rss[phase] = math.max(rss[phase] ?? 0, ProcessInfo.currentRss);
    if (!indexed) {
      indexed = true;
      if (!baseline) scene.replace(items);
    }
    if (baseline) {
      while (cursor < items.length && items[cursor].progress <= ms) {
        final e = items[cursor++];
        controller!.addDanmaku(
          DanmakuContentItem(
            e.content,
            extra: danmakuId(e),
            fontSize: options.fontSize * e.fontsize / 25,
            color: Color(0xff000000 | e.color),
            isColorful: e.colorful == DmColorfulType.VipGradualColor,
          ),
        );
      }
    } else {
      // Repaint each display frame, interpolating between media position events.
      if (ms != lastMedia) {
        anchorElapsed = elapsed;
        lastMedia = ms;
      }
      clock.value =
          ms + math.min(100, (elapsed - anchorElapsed).inMilliseconds);
    }
  }

  int lastMedia = -1;
  Duration anchorElapsed = Duration.zero;
  Future<void> _seek() async {
    controller?.clear();
    cursor = 0;
    leg = 1;
    _seekPaint.start();
    _step = 'seek';
    await player.seekMedia(Duration(milliseconds: start + 1500));
    _seekCommandUs = _seekPaint.elapsedMicroseconds;
    _step = 'landing';
    final landed = await player.stream.position
        .firstWhere((p) => (p.inMilliseconds - start - 1500).abs() < 700)
        .timeout(
          const Duration(seconds: 2),
          onTimeout: () => player.state.position,
        );
    _seekPositionUs = _seekPaint.elapsedMicroseconds;
    _step = 'replay';
    _seekOffset = landed.inMilliseconds - start - 1500;
    ready = true;
  }

  Future<void> _finish() async {
    _step = 'pause';
    await player.pause();
    _step = 'flush';
    await perf.appPerformance.stop();
    final report = perf.appPerformance.report!;
    final view = PlatformDispatcher.instance.views.first;
    final phases = {
      for (final label in ['cold', 'steady', 'seek'])
        label: _stats(label, report),
    };
    final preload = leadMs > 0 ? _stats('preload', report) : null;
    final complete =
        !view.physicalSize.isEmpty &&
        player.state.width > 0 &&
        _seekOffset != null &&
        _seekOffset!.abs() < 700 &&
        !_seekPaint.isRunning &&
        report.unreportedFrames == 0 &&
        report.omittedFrames == 0 &&
        report.omittedSpans == 0 &&
        (preload == null ||
            preload['frames'] != 0 &&
                preload['frames'] == preload['expectedTimings']) &&
        phases.values.every(
          (p) =>
              p['frames'] != 0 &&
              p['frames'] == p['expectedTimings'] &&
              p['paintFrames'] != 0 &&
              p['ids'] == items.length &&
              p['minPerPaint'] == items.length &&
              p['maxPerPaint'] == items.length,
        );
    // Keep diagnostic counts for a missed phase and never report it as
    // a valid timing. A failed stress case must not hide smaller cases.

    final result = <String, Object?>{
      'renderer': renderer,
      if (Platform.isAndroid) 'decoding': _software ? 'software' : 'auto',
      'complete': complete,
      'profile': true,
      'seekErrorMs': _seekOffset,
      'seekCommandUs': _seekCommandUs,
      'seekPositionUs': _seekPositionUs,
      'seekToPaintUs': _seekPaint.isRunning
          ? null
          : _seekPaint.elapsedMicroseconds,
      // Relative labels make it possible to independently reproduce every
      // percentile without storing engine frame numbers or timestamps.
      'phaseOrder': [
        for (final f in report.frames)
          switch (labels[f.number]) {
            'preload' => 'p',
            'cold' => 'c',
            'steady' => 's',
            'seek' => 'r',
            _ => '-',
          },
      ].join(),
      'atlasBytes': scene.atlasBytes,
      if (!baseline) 'rendering': scene.renderingStats,
      'sample': sample,
      'startMs': start,
      if (preload != null) ...{
        'leadMs': leadMs,
        'preload': preload,
      },
      'expected': items.length,
      'view': [view.physicalSize.width, view.physicalSize.height],
      'dpr': view.devicePixelRatio,
      'hz': perf.displayRefreshRate(PlatformDispatcher.instance),
      'video': player.state.width,
      'report': report,
      'phases': phases,
    };
    widget.result.complete((data: result, release: player.dispose));
  }

  Map<String, Object?> _stats(String p, perf.PerformanceReport report) {
    final stats = perf.FrameStats([
      for (final f in report.frames)
        if (labels[f.number] == p) f,
    ]);
    double? ms(perf.Distribution values, int percentile) {
      final us = values.percentile(percentile);
      return us == null ? null : us / 1000;
    }

    return {
      'frames': stats.count,
      'expectedTimings': labels.values.where((label) => label == p).length,
      'timings': stats,
      'ids': drawn[p]?.length ?? 0,
      'draws': calls[p] ?? 0,
      'paintFrames': paintFrames[p]?.length ?? 0,
      'minPerPaint': perFrame[p]?.values.reduce(math.min) ?? 0,
      'maxPerPaint': perFrame[p]?.values.reduce(math.max) ?? 0,
      'ui95': ms(stats.build, 95),
      'ui99': ms(stats.build, 99),
      'raster95': ms(stats.raster, 95),
      'raster99': ms(stats.raster, 99),
      'over': stats.overBudget,
      'rssMiB': (rss[p] ?? 0) / 1048576,
    };
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xff000000),
    child: Center(
      child: FittedBox(
        child: SizedBox(
          width: 640,
          height: 360,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (video case final v?) SimpleVideo(controller: v),
              if (baseline)
                DanmakuScreen<String>(
                  size: const Size(640, 360),
                  option: options,
                  createdController: (c) => controller = c,
                )
              else
                RepaintBoundary(
                  child: CustomPaint(painter: _Painter(scene, clock, observe)),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _Painter extends CustomPainter {
  _Painter(this.scene, this.clock, this.observe) : super(repaint: clock);
  final FullDanmakuScene scene;
  final ValueNotifier<int> clock;
  final void Function(String) observe;
  @override
  void paint(Canvas c, Size s) =>
      scene.paint(c, s, clock.value, onDraw: observe);
  @override
  bool shouldRepaint(_Painter old) => true;
}
