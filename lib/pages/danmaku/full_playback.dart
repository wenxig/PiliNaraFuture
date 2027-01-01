import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/danmaku/data/source.dart';
import 'package:pilinarafuture/features/danmaku/rendering/scene.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/segment.dart';
import 'package:pilinarafuture/pages/danmaku/view.dart';
import 'package:pilinarafuture/playback/source.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/services/danmaku/download_queue.dart';
import 'package:pilinarafuture/services/danmaku/session.dart';
import 'package:pilinarafuture/utils/utils.dart';

class FullDanmakuPlayback extends StatefulWidget {
  const FullDanmakuPlayback({
    super.key,
    required this.config,
    required this.revision,
  });
  final PlDanmaku config;
  final int revision;
  @override
  State<FullDanmakuPlayback> createState() => _FullState();
}

class _FullState extends State<FullDanmakuPlayback>
    with SingleTickerProviderStateMixin {
  late final player = widget.config.playerController;
  DanmakuDownloadQueue? queue;
  late FullDanmakuScene scene = _scene();
  FullDanmakuScene _scene() => FullDanmakuScene(
    DanmakuOptions.get(notFullscreen: widget.config.notFullscreen),
    atlasScale:
        WidgetsBinding
            .instance
            .platformDispatcher
            .implicitView
            ?.devicePixelRatio ??
        1,
  );
  final clock = ValueNotifier(0);
  final elapsed = Stopwatch();
  late final Ticker ticker;
  int anchor = 0, window = -1, generation = 0;
  List<DanmakuElem> local = [], online = [];
  Future<List<DanmakuElem>>? fileItems;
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
      ..addPositionListener(_sync)
      ..addStatusListener(_status);
    queue = archiveSession.current;
    queue?.archiveRevision.addListener(_onRevision);
    if (queue == null) {
      archiveSession.ready.then((_) {
        if (!mounted) return;
        queue = archiveSession.current;
        queue?.archiveRevision.addListener(_onRevision);
        _archiveChanged();
      }, onError: (Object _) {});
    }
    _sync(Duration(milliseconds: player.positionInMilliseconds));
    _status(player.playerStatus);
  }

  void _sync(Duration position) {
    anchor = position.inMilliseconds;
    elapsed.reset();
    _position(anchor);
  }

  void _status(PlayerStatus status) {
    _sync(Duration(milliseconds: player.positionInMilliseconds));
    if (status.isPlaying) {
      elapsed.start();
      if (!ticker.isActive) ticker.start();
    } else {
      elapsed.stop();
      ticker.stop();
    }
  }

  void _position(int ms) {
    clock.value = ms;
    final bucket = ms ~/ 30000;
    if (window != bucket) {
      window = bucket;
      _load();
    }
  }

  int get start => math.max(
    0,
    window * 30000 -
        math.max(
          30000,
          math
              .max(
                scene.options.durationInMilliseconds,
                scene.options.staticDurationInMilliseconds,
              )
              .ceil(),
        ),
  );
  int get end => (window + 2) * 30000;
  void _onRevision() {
    if (queue?.archiveRevision.value == widget.config.cid) _archiveChanged();
  }

  void _archiveChanged() {
    local = queue?.archive.window(widget.config.cid, start, end) ?? [];
    _replace();
  }

  void _replace() {
    scene.replace([...local, ...online]);
    if (mounted) setState(() {});
  }

  Timer? retry;
  Future<void> _load() async {
    final token = ++generation;
    retry?.cancel();
    final from = start, to = end;
    online = online
        .where((e) => e.progress < to && (e.progress >= from || e.mode == 7))
        .toList();
    _archiveChanged();
    try {
      Iterable<DanmakuElem> items;
      var failed = false;
      if (widget.config.isFileSource) {
        items = await (fileItems ??= readLocalDanmaku(
          player.dataSource as FileSource,
        ));
      } else {
        final results = await Future.wait([
          for (
            var i = DanmakuSegment.indexAt(from);
            i <= DanmakuSegment.indexAt(to - 1) &&
                (player.duration.value <= 0 ||
                    i * DanmakuSegment.milliseconds <
                        player.duration.value * 1000);
            i++
          )
            player.segments.read(widget.config.cid, i),
        ]);
        failed = results.any((r) => !r.isSuccess);
        items = results.expand(
          (r) => r.dataOrNull?.elems ?? const <DanmakuElem>[],
        );
      }
      if (!mounted || token != generation) return;
      online = items
          .where((e) => (e.progress >= from || e.mode == 7) && e.progress < to)
          .toList();
      _replace();
      if (failed) retry = Timer(const Duration(seconds: 10), _load);
    } catch (e, s) {
      Utils.reportError(e, s);
      if (mounted && token == generation) {
        fileItems = null;
        retry = Timer(const Duration(seconds: 10), _load);
      }
    }
  }

  @override
  void didUpdateWidget(FullDanmakuPlayback old) {
    super.didUpdateWidget(old);
    if (old.config.notFullscreen != widget.config.notFullscreen ||
        old.revision != widget.revision) {
      scene.dispose();
      scene = _scene();
      scene.replace([...local, ...online]);
    }
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(
        size: widget.config.size,
        painter: FullDanmakuPainter(scene, clock),
      ),
    ),
  );
  @override
  void dispose() {
    generation++;
    retry?.cancel();
    player
      ..removePositionListener(_sync)
      ..removeStatusListener(_status);
    queue?.archiveRevision.removeListener(_onRevision);
    ticker.dispose();
    clock.dispose();
    scene.dispose();
    super.dispose();
  }
}
