// Run the profile executable with DM_BENCH_DIR, DM_RENDERER and DM_SAMPLE.
// The fixture directory contains segment-*.pb and the matching local video.mp4.
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui';

import 'package:canvas_danmaku/base_danmaku_painter.dart';
import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/pages/danmaku/full_canvas.dart';
import 'package:pilinarafuture/services/danmaku/archive.dart';

const options = DanmakuOption(
  fontSize: 15,
  strokeWidth: 1.5,
  massiveMode: true,
  duration: 10,
);
final directory = Directory(Platform.environment['DM_BENCH_DIR']!);
final renderer = Platform.environment['DM_RENDERER'] ?? 'full';
final baseline = renderer == 'baseline';
final sample = Platform.environment['DM_SAMPLE'] ?? 'real-1000';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  runApp(
    const Directionality(textDirection: TextDirection.ltr, child: Bench()),
  );
}

class Bench extends StatefulWidget {
  const Bench({super.key});
  @override
  State<Bench> createState() => _BenchState();
}

class _BenchState extends State<Bench> with SingleTickerProviderStateMixin {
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
  final timings = <FrameTiming>[];
  final drawn = <String, Set<String>>{};
  final calls = <String, int>{}, paintFrames = <String, Set<int>>{};
  final rss = <String, int>{};
  var start = 0, cursor = 0, leg = 0, ready = false;
  String phase = '';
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
    SchedulerBinding.instance.addTimingsCallback(timings.addAll);
    BaseDanmakuPainter.benchmarkDraw = (item) =>
        observe(item.content.extra as String);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  Future<void> _start() async {
    final pool = <String, DanmakuElem>{};
    for (final f in directory.listSync().whereType<File>().where(
      (f) => f.path.endsWith('.pb'),
    )) {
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
    player = await Player.create();
    video = await VideoController.create(player);
    setState(() {});
    await player.setVolume(0);
    await player.open(Media('${directory.path}/video.mp4'), play: false);
    await player.seek(Duration(milliseconds: start));
    await player.play();
    ready = true;
    ticker.start();
  }

  int beginFrame = -1;
  void _tick(Duration elapsed) {
    if (!ready) return;
    final ms = player.state.position.inMilliseconds;
    final dt = ms - start;
    if (dt < 0 || dt > 15000) return;
    if (leg == 0 && dt >= 4200) {
      ready = false;
      _seek();
      return;
    }
    if (leg == 1 && dt >= 3200) {
      ready = false;
      ticker.stop();
      _finish();
      return;
    }
    phase = leg == 1
        ? 'seek'
        : dt < 1200
        ? 'cold'
        : 'steady';
    labels[frame] = phase;
    rss[phase] = math.max(rss[phase] ?? 0, ProcessInfo.currentRss);
    if (beginFrame < 0) {
      beginFrame = frame;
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
    await player.seek(Duration(milliseconds: start + 1500));
    await player.stream.position
        .firstWhere((p) => (p.inMilliseconds - start - 1500).abs() < 700)
        .timeout(
          const Duration(seconds: 2),
          onTimeout: () => player.state.position,
        );
    ready = true;
  }

  Future<void> _finish() async {
    await player.pause();
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    final view = PlatformDispatcher.instance.views.first;
    final result = <String, Object?>{
      'renderer': renderer,
      'atlasBytes': scene.atlasBytes,
      'sample': sample,
      'startMs': start,
      'expected': items.length,
      'view': [view.physicalSize.width, view.physicalSize.height],
      'dpr': view.devicePixelRatio,
      'hz': view.display.refreshRate,
      'video': player.state.width,
      'phases': {
        for (final label in ['cold', 'steady', 'seek'])
          label: _stats(label, view.display.refreshRate),
      },
    };
    File('${directory.path}/$renderer-$sample.json')
        .writeAsStringSync(jsonEncode(result));
    exit(0);
  }

  Map<String, Object?> _stats(String p, double hz) {
    final frames = timings.where((t) => labels[t.frameNumber] == p).toList();
    final ui = [for (final f in frames) f.buildDuration.inMicroseconds]..sort();
    final raster = [for (final f in frames) f.rasterDuration.inMicroseconds]
      ..sort();
    double percentile(List<int> a, double q) =>
        a.isEmpty ? 0 : a[(a.length * q).ceil() - 1] / 1000;
    return {
      'frames': frames.length,
      'ids': drawn[p]?.length ?? 0,
      'draws': calls[p] ?? 0,
      'paintFrames': paintFrames[p]?.length ?? 0,
      'minPerPaint': perFrame[p]?.values.reduce(math.min) ?? 0,
      'maxPerPaint': perFrame[p]?.values.reduce(math.max) ?? 0,
      'ui95': percentile(ui, .95),
      'ui99': percentile(ui, .99),
      'raster95': percentile(raster, .95),
      'raster99': percentile(raster, .99),
      'over': frames
          .where(
            (f) =>
                math.max(
                  f.buildDuration.inMicroseconds,
                  f.rasterDuration.inMicroseconds,
                ) >
                1000000 / hz,
          )
          .length,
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
