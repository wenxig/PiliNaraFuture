// An interactive, offline profile. Uses the app's track, controller and both
// overlays. Only synthetic markers are added to the isolated local clip.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart'
    show debugPrintSynchronously, kProfileMode;
import 'package:flutter/gestures.dart' show GestureBinding;
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

import 'package:pilinarafuture/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/features/player/presentation/progress_track.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart' as perf;
import 'package:pilinarafuture/pages/danmaku/view.dart';
import 'package:pilinarafuture/playback/danmaku_clock.dart';
import 'package:pilinarafuture/playback/source.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    show PlaybackCommands;
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

import 'fixtures.dart';
import 'scrub_trace.dart';
import 'video_output.dart';
import 'video_workload.dart';
import 'window.dart';

const _cid = 1;
int _errors = 0;
void _error(Object e) {
  _errors++;
  debugPrintSynchronously('PNF_PLAYER_FAILURE ${e.runtimeType}');
}

Future<void> runScrubProfile() => HttpOverrides.runZoned(
  _run,
  createHttpClient: (_) {
    _errors++;
    throw StateError('Offline player attempted network access');
  },
);

Future<void> _run() async {
  if (!kProfileMode || !Platform.isAndroid) {
    throw UnsupportedError('Expected Android profile');
  }
  final binding = WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) => _error(details.exception);
  binding.platformDispatcher.onError = (e, stack) {
    _error(e);
    return true;
  };
  await prepareBenchmarkWindow();
  MediaKit.ensureInitialized();
  await loadChineseStrings();
  await openFixtureStorage();
  await prefs.writeAll([
    K.feedBackEnable.to(false),
    K.showSeekPreview.to(false),
    K.mergeDanmaku.to(false),
    K.danmakuOpacity.to(1.0),
    K.fullDanmaku.to(true),
    K.danmakuDuration.to(12.0),
    K.danmakuStaticDuration.to(12.0),
  ]);
  final workload = await VideoWorkload.open();
  final source = FileSource(
    dir: workload.directory.path,
    isMp4: true,
    hasDashAudio: false,
    typeTag: '',
  );
  final video = File.fromUri(workload.directory.uri.resolve('video.mp4'));
  await video.rename(source.videoSource);
  final markers = File.fromUri(
    workload.directory.uri.resolve(MediaFiles.danmakuName),
  );
  await markers.writeAsBytes(scrubMarkers().writeToBuffer());
  final (player, screen) = await createBenchmarkOutput(software: false);
  final done = Completer<int>();
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xff77c7fd),
          brightness: Brightness.dark,
        ),
      ),
      home: _Scrub(player, screen, source, done),
    ),
  );
  final count = await done.future.timeout(const Duration(minutes: 12));
  runApp(const SizedBox.shrink());
  await binding.endOfFrame;
  await player.dispose();
  await workload.close();
  await closeFixtureStorage();
  if (_errors != 0) throw StateError('Failed player fixture');
  debugPrintSynchronously('PNF_PLAYER_DONE $count');
  await stdout.flush();
  exit(0);
}

DmSegMobileReply scrubMarkers() => DmSegMobileReply(
  elems: [
    for (var i = 0; i < 32; i++)
      DanmakuElem(
        idStr: 'background-$i',
        progress: 1200 * i,
        mode: 1,
        color: 0xffffff,
        content: '片段 $i',
        fontsize: 18,
        weight: 10,
      ),
    for (final (mode, color, text) in const [
      (1, 0xff4848, '红色向左'),
      (6, 0x33ff78, '绿色向右'),
      (5, 0x53a1ff, '蓝色固定'),
    ])
      DanmakuElem(
        idStr: 'marker-$mode',
        progress: 14000,
        mode: mode,
        color: color,
        content: text,
        fontsize: 25,
        weight: 10,
      ),
  ],
);

class _NoChapters implements ProgressMarkers {
  @override
  bool get isFileSource => true;
  @override
  List<Segment> get segmentProgressList => const [];
  @override
  List<ViewPointSegment> get viewPointList => const [];
  @override
  final showVP = signal(false);
  @override
  final showDmTrendChart = signal(false);
  @override
  final dmTrend = signal<LoadingState<List<double>>?>(null);
}

class _Scrub extends StatefulWidget {
  const _Scrub(this.player, this.screen, this.source, this.done);
  final Player player;
  final VideoController screen;
  final FileSource source;
  final Completer<int> done;
  @override
  State<_Scrub> createState() => _ScrubState();
}

class _ScrubState extends State<_Scrub> with SingleTickerProviderStateMixin {
  late final controls = AnimationController(vsync: this, value: 1);
  final chapters = _NoChapters();
  PlPlayerController? _controller;
  final _listeners = <StreamSubscription<dynamic>>[];
  final _display = ValueNotifier(0);
  Player get player => widget.player;
  int get mediaMs => player.state.position.inMilliseconds;
  bool _cancel = false;
  bool _settling = false;
  Timer? _timer;
  ScrubTrace? _trace;
  int _completed = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_open()));
  }

  Future<void> _open() async {
    await player.setVolume(0);
    await player.openMedia(
      Media(widget.source.videoSource, start: const Duration(seconds: 20)),
      play: false,
    );
    await widget.screen.waitUntilFirstFrameRendered.timeout(
      const Duration(seconds: 10),
    );
    final duration = player.state.duration;
    if (duration.inSeconds < 27) throw StateError('Clip too short');
    final c = PlPlayerController.forShorts(player, _cid, duration)
      ..dataSource = widget.source;
    void sample(Duration p) {
      if (!mounted) return;
      c.syncShortsPosition(p);
      if (!c.isSeeking.peek()) c.position.value = p.inSeconds;
    }

    c.danmakuClock.addListener(_observe);
    sample(player.state.position);
    _display.value = mediaMs;
    _listeners
      ..add(player.stream.position.listen(sample))
      ..add(
        player.stream.playing.listen((playing) {
          if (!mounted) return;
          c.syncShortsPlaying(playing);
          setState(() {});
        }),
      );
    setState(() => _controller = c);
    debugPrintSynchronously('PNF_PLAYER_READY');
  }

  void _observe(DanmakuTime event) {
    _trace?.observe(event);
    _display.value = event.ms;
  }

  void _down(PointerDownEvent event) {
    if (_settling || _trace != null) return;
    _trace = ScrubTrace(
      mediaMs,
      paused: !player.state.playing,
      full: _controller!.fullDanmaku.peek(),
    );
    perf.appPerformance
      ..scene = perf.Scene.video
      ..start();
    // The device runner lifts its contact on every path. For this one
    // explicitly armed case, ask Flutter to cancel the actual pointer.
    if (_cancel) {
      _timer = Timer(const Duration(milliseconds: 260), () {
        if (mounted && _controller!.danmakuClock.previewing) {
          GestureBinding.instance.cancelPointer(event.pointer);
        }
      });
    }
  }

  Future<void> _up({required bool cancelled}) async {
    _timer?.cancel();
    final trace = _trace;
    if (trace == null || _settling) return;
    trace.cancelled = cancelled;
    setState(() {
      _settling = true;
      _cancel = false;
    });
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await perf.appPerformance.stop();
    if (!mounted) return;
    final report = perf.appPerformance.report!;
    final result = trace.result(
      mediaMs: mediaMs,
      seeks: report.spans
          .where(
            (s) =>
                s.operation == perf.Operation.seek &&
                s.outcome == perf.Outcome.success,
          )
          .length,
      previewing: _controller!.danmakuClock.previewing,
      playing: player.state.playing,
    );
    result['frames'] = report.frames.length;
    result['over'] = report.frameStats.overBudget;
    result['missing'] =
        report.unreportedFrames + report.omittedFrames + report.omittedSpans;
    result['errors'] = _errors;
    debugPrintSynchronously('PNF_PLAYER ${jsonEncode(result)}');
    perf.appPerformance.clear();
    _trace = null;
    setState(() {
      _settling = false;
      _completed++;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final listener in _listeners) {
      unawaited(listener.cancel());
    }
    _controller?.danmakuClock.removeListener(_observe);
    _controller?.detachShorts();
    controls.dispose();
    _display.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _controller;
    final primary = Theme.of(context).colorScheme.primary;
    final playing = player.state.playing;
    final locked = _settling || _trace != null;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(vertical: 28),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                '离线进度条测试',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            const SizedBox(height: 18),
            AspectRatio(
              aspectRatio: 4 / 3,
              child: LayoutBuilder(
                builder: (_, box) => Stack(
                  fit: StackFit.expand,
                  children: [
                    SimpleVideo(controller: widget.screen),
                    if (c != null)
                      PlDanmaku(
                        cid: _cid,
                        playerController: c,
                        isFullScreen: false,
                        isFileSource: true,
                        size: box.biggest,
                      ),
                  ],
                ),
              ),
            ),
            if (c == null)
              const LinearProgressIndicator()
            else ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: ValueListenableBuilder<int>(
                  valueListenable: _display,
                  builder: (_, ms, _) => Text(
                    '${(ms / 1000).toStringAsFixed(3)} s   /   ${c.duration.peek()} s · ${playing ? '播放中' : '暂停'}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                child: IgnorePointer(
                  ignoring: _settling,
                  child: Listener(
                    onPointerDown: _down,
                    onPointerUp: (_) => unawaited(_up(cancelled: false)),
                    onPointerCancel: (_) => unawaited(_up(cancelled: true)),
                    child: PlaybackTrack(
                      controller: c,
                      markers: chapters,
                      primary: primary,
                      isPipMode: false,
                      controls: controls,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _settling
                          ? '核对落点…'
                          : '已记录 $_completed 次 · ${c.fullDanmaku.peek() ? '全弹幕' : '普通弹幕'}',
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        FilledButton(
                          onPressed: locked
                              ? null
                              : () => playing ? player.pause() : player.play(),
                          child: Text(playing ? '暂停' : '播放'),
                        ),
                        OutlinedButton(
                          onPressed: locked
                              ? null
                              : () => c.seekTo(const Duration(seconds: 20)),
                          child: const Text('回到 20 秒'),
                        ),
                        OutlinedButton(
                          onPressed: locked
                              ? null
                              : () => setState(
                                  () => c.fullDanmaku.value = !c.fullDanmaku
                                      .peek(),
                                ),
                          child: Text(c.fullDanmaku.peek() ? '普通弹幕' : '全弹幕'),
                        ),
                        OutlinedButton(
                          onPressed: locked
                              ? null
                              : () => setState(() => _cancel = !_cancel),
                          child: Text(_cancel ? '已开启取消' : '下次拖动取消'),
                        ),
                        TextButton(
                          onPressed: locked
                              ? null
                              : () => widget.done.complete(_completed),
                          child: const Text('结束测试'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
