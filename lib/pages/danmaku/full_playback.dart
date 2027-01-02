import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/danmaku/application/submissions.dart';
import 'package:pilinarafuture/features/danmaku/application/window.dart';
import 'package:pilinarafuture/features/danmaku/data/source.dart';
import 'package:pilinarafuture/features/danmaku/rendering/scene.dart';
import 'package:pilinarafuture/playback/danmaku_clock.dart';
import 'package:pilinarafuture/playback/source.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/services/danmaku/download_queue.dart';
import 'package:pilinarafuture/services/danmaku/session.dart';
import 'package:pilinarafuture/utils/utils.dart';

class FullDanmakuPlayback extends StatefulWidget {
  const FullDanmakuPlayback({
    super.key,
    required this.player,
    required this.cid,
    required this.file,
    required this.size,
    required this.notFullscreen,
    required this.revision,
  });
  final PlPlayerController player;
  final int cid;
  final bool file;
  final Size size;
  final bool notFullscreen;
  final int revision;
  @override
  State<FullDanmakuPlayback> createState() => _FullState();
}

class _FullState extends State<FullDanmakuPlayback>
    with SingleTickerProviderStateMixin {
  late final player = widget.player;
  DanmakuDownloadQueue? queue;
  late FullDanmakuScene scene;
  double? _density;
  final clock = _PaintClock();
  (DanmakuSubmissions?, int?)? _shown;
  void _replace() {
    final posted = player.segments.submissions(widget.cid);
    _shown = (posted, posted?.revision);
    scene.replace(posted?.overlay(window.items) ?? window.items);
    clock.redraw();
  }

  late final window = DanmakuWindow(
    cid: widget.cid,
    archive: (start, end) async =>
        await archiveSession.current?.archive.readWindow(
          widget.cid,
          start,
          end,
        ) ??
        const [],
    segment: player.segments.read,
    durationMs: () => player.duration.peek() * 1000,
    file: widget.file
        ? () => readLocalDanmaku(player.dataSource as FileSource)
        : null,
    onChange: (_) => _replace(),
    onError: Utils.reportError,
  );

  final elapsed = Stopwatch();
  late final Ticker ticker;
  int anchor = 0;
  int _lifetimeMs = 0;

  @override
  void initState() {
    super.initState();
    ticker = createTicker((_) {
      final state = player.videoPlayerController?.state;
      final advance = state?.buffering == true
          ? 0
          : (math.min(elapsed.elapsedMilliseconds, 350) * player.playbackSpeed)
                .round();
      _position(anchor + advance);
    });
    player
      ..danmakuClock.addListener(_sync)
      ..addStatusListener(_status);
    queue = archiveSession.current;
    queue?.archiveRevision.addListener(_onRevision);
    if (queue == null) {
      archiveSession.ready.then((_) {
        if (!mounted) return;
        queue = archiveSession.current;
        queue?.archiveRevision.addListener(_onRevision);
        window.refreshArchive();
      }, onError: (Object _) {});
    }
  }

  void _sync(DanmakuTime time) {
    if (time.replace) {
      final posts = player.segments.submissions(widget.cid);
      if (_shown != (posts, posts?.revision)) _replace();
    }
    elapsed.reset();
    if (time.preview) {
      _running(false);
      if (window.contains(time.ms)) clock.value = time.ms;
      return;
    }
    anchor = time.ms;
    _position(anchor);
    _running(player.playerStatus.isPlaying);
  }

  void _status(PlayerStatus status) {
    _sync(player.danmakuClock.current(player.positionInMilliseconds));
  }

  void _running(bool value) {
    if (value) {
      if (ticker.isActive) return;
      elapsed.start();
      ticker.start();
    } else {
      elapsed.stop();
      if (ticker.isActive) ticker.stop();
    }
  }

  void _position(int ms) {
    clock.value = ms;
    window.move(ms, lifetimeMs: _lifetimeMs);
  }

  void _onRevision() {
    if (queue?.archiveRevision.value == widget.cid) window.refreshArchive();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final density = MediaQuery.devicePixelRatioOf(context);
    if (_density == density) return;
    final initial = _density == null;
    if (!initial) scene.dispose();
    _density = density;
    _configure(initial: initial);
    if (initial) _status(player.playerStatus);
  }

  void _configure({bool initial = false}) {
    final options = DanmakuOptions.get(notFullscreen: widget.notFullscreen);
    scene = FullDanmakuScene(
      options,
      atlasScale: _density!,
      playbackRate: () =>
          player.danmakuClock.previewing ? 1 : player.playbackSpeed,
    );
    _lifetimeMs = math
        .max(
          options.durationInMilliseconds,
          options.staticDurationInMilliseconds,
        )
        .ceil();
    _replace();
    if (!initial) window.move(anchor, lifetimeMs: _lifetimeMs);
  }

  @override
  void didUpdateWidget(FullDanmakuPlayback old) {
    super.didUpdateWidget(old);
    if (old.notFullscreen != widget.notFullscreen ||
        old.revision != widget.revision) {
      scene.dispose();
      _configure();
    }
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        size: widget.size,
        painter: FullDanmakuPainter(scene, clock),
      ),
    ),
  );
  @override
  void dispose() {
    window.close();
    player
      ..danmakuClock.removeListener(_sync)
      ..removeStatusListener(_status);
    queue?.archiveRevision.removeListener(_onRevision);
    ticker.dispose();
    clock.dispose();
    scene.dispose();
    super.dispose();
  }
}

/// A new batch can arrive while paused. Repaint the canvas without rebuilding
/// the widget subtree or advancing the media clock.
final class _PaintClock extends ValueNotifier<int> {
  _PaintClock() : super(0);
  void redraw() => notifyListeners();
}
