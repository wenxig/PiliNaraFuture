import 'dart:math';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/danmaku/rendering/presenter.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/danmaku/controller.dart';
import 'package:pilinarafuture/pages/danmaku/featured_overlay.dart';
import 'package:pilinarafuture/pages/danmaku/full_playback.dart';
import 'package:pilinarafuture/playback/danmaku_clock.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/settings/danmaku_merge.dart';
import 'package:pilinarafuture/settings/projection.dart';
import 'package:pilinarafuture/state/signals.dart';

/// 传入播放器控制器，监听播放进度，加载对应弹幕
class PlDanmaku extends StatelessWidget {
  final int? aid;
  final int cid;
  final PlPlayerController playerController;
  final bool isPipMode;
  final bool isFullScreen;
  final bool isFileSource;
  final Size size;

  const PlDanmaku({
    super.key,
    this.aid,
    required this.cid,
    required this.playerController,
    this.isPipMode = false,
    required this.isFullScreen,
    required this.isFileSource,
    required this.size,
  });

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) {
      final full = playerController.fullDanmaku.value;
      final enabled = playerController.enableShowDanmaku.value;
      final opacity = enabled ? playerController.danmakuOpacity.value : 0.0;
      if (full && !enabled) return const SizedBox.shrink();
      return AnimatedOpacity(
        curve: AppMotion.out,
        opacity: opacity,
        duration: AppMotion.duration(context, AppMotion.instant),
        child: Stack(
          children: [
            if (full)
              FullDanmakuPlayback(
                key: ValueKey((playerController, cid, isFileSource)),
                player: playerController,
                cid: cid,
                file: isFileSource,
                size: size,
                notFullscreen: notFullscreen,
                revision: playerController.fullDanmakuSettings.value,
              )
            else
              SettingsProjection<DanmakuMergeOptions>.builder(
                keys: DanmakuMergePreferences.keys,
                read: DanmakuMergePreferences.read,
                builder: (context, options) => _InteractiveDanmaku(
                  this,
                  options,
                  key: ValueKey((
                    playerController,
                    cid,
                    isFileSource,
                    options.rules.enabled ? options.rules : null,
                  )),
                ),
              ),
            if (aid case final aid?
                when !isFileSource && !isPipMode && opacity > 0)
              Positioned.fill(
                child: FeaturedDanmakuOverlay(
                  aid: aid,
                  cid: cid,
                  player: playerController,
                ),
              ),
          ],
        ),
      );
    },
  );

  bool get notFullscreen => !isFullScreen || isPipMode;
}

class _InteractiveDanmaku extends StatefulWidget {
  const _InteractiveDanmaku(this.config, this.options, {super.key});
  final DanmakuMergeOptions options;
  final PlDanmaku config;
  @override
  State<_InteractiveDanmaku> createState() => _PlDanmakuState();
}

class _PlDanmakuState extends State<_InteractiveDanmaku> {
  PlPlayerController get playerController => widget.config.playerController;

  late final PlDanmakuController _plDanmakuController;
  DanmakuController<DanmakuExtra>? _controller;
  late final _presenter = DanmakuPresenter(_plDanmakuController.metadataFor);
  late final EffectCleanup _visibility;
  int? _scheduled;

  void _scheduleRefresh() {
    if (!mounted) return;
    _scheduled ??= WidgetsBinding.instance.scheduleFrameCallback((_) {
      _scheduled = null;
      if (mounted) _refresh();
    });
  }

  void _refresh() {
    if (!playerController.enableShowDanmaku.peek()) {
      _plDanmakuController.suspend();
      _controller?.pause();
      return;
    }
    _sync(
      playerController.danmakuClock.current(
        playerController.positionInMilliseconds,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      debugPrint(
        '[PlDanmaku] init state=${identityHashCode(this)} cid=${widget.config.cid} '
        'fileSource=${widget.config.isFileSource} fullScreen=${widget.config.isFullScreen} '
        'pip=${widget.config.isPipMode}',
      );
    }
    _plDanmakuController = PlDanmakuController(
      widget.config.cid,
      playerController,
      widget.config.isFileSource,
      widget.options.rules,
      _scheduleRefresh,
    );
    _visibility = playerController.enableShowDanmaku.listenChanges(
      (_) => _refresh(),
    );
    playerController
      ..addStatusListener(playerListener)
      ..danmakuClock.addListener(_sync);
    if (!widget.config.isPipMode) {
      playerController.danmakuMaskPath.addListener(_onMaskPathChanged);
    }
  }

  void _onMaskPathChanged() =>
      _controller?.setMask(playerController.danmakuMaskPath.value);

  @override
  void didUpdateWidget(_InteractiveDanmaku oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.config.notFullscreen != widget.config.notFullscreen &&
        !DanmakuOptions.sameFontScale) {
      _controller?.updateOption(
        DanmakuOptions.get(
          notFullscreen: widget.config.notFullscreen,
          speed: playerController.playbackSpeed,
        ),
      );
    }
    if (oldWidget.config.isPipMode != widget.config.isPipMode) {
      if (widget.config.isPipMode) {
        playerController.danmakuMaskPath.removeListener(_onMaskPathChanged);
        _controller?.setMask(null);
      } else {
        playerController.danmakuMaskPath.addListener(_onMaskPathChanged);
        _onMaskPathChanged();
      }
    }
  }

  void playerListener(PlayerStatus status) {
    final canvas = _controller;
    if (canvas == null) return;
    if (status.isPlaying &&
        !playerController.danmakuClock.previewing &&
        playerController.enableShowDanmaku.peek() &&
        (playerController.showDanmaku || widget.config.isPipMode)) {
      if (!canvas.running) canvas.resume();
    } else if (canvas.running) {
      canvas.pause();
    }
  }

  void _sync(DanmakuTime time) {
    final canvas = _controller;
    if (canvas == null ||
        !playerController.enableShowDanmaku.peek() ||
        (!playerController.showDanmaku && !widget.config.isPipMode)) {
      _plDanmakuController.suspend();
      if (canvas != null && canvas.running) canvas.pause();
      return;
    }
    playerListener(playerController.playerStatus);
    final rate = playerController.playbackSpeed;
    final options = canvas.option;
    // Include a preceding lifetime for collision decisions. Constant-speed
    // text also needs time for its own width to pass beyond the left edge.
    final span =
        max(
          options.durationInMilliseconds,
          options.staticDurationInMilliseconds,
        ) *
        rate;
    final history = max(
      30000,
      (span * (options.scrollFixedVelocity ? 4 : 2)).ceil(),
    );
    final frame = _plDanmakuController.frame(
      !time.replace && canvas.needsLayout()
          ? (ms: time.ms, preview: time.preview, replace: true)
          : time,
      rate: rate,
      lookBackMs: history,
    );
    if (frame == null) return;
    final trace = frame.replace
        ? appPerformance.begin(Operation.danmakuRestore)
        : null;
    try {
      final filters = playerController.filters;
      canvas.present(
        DanmakuBatch(
          positionMs: time.ms,
          rate: rate,
          replace: frame.replace,
          cues: _presenter.prepare(
            frame.items,
            style: widget.options.style,
            minWeight: DanmakuOptions.danmakuWeight,
            filter: DanmakuOptions.danmakuFilterEnabled && !filters.isEmpty
                ? filters
                : null,
            blockColorful: DanmakuOptions.blockColorful,
            showVip: playerController.showVipDanmaku,
          ),
        ),
      );
      trace?.end();
    } catch (_) {
      trace?.end(Outcome.failed);
      rethrow;
    }
  }

  @override
  void dispose() {
    playerController.danmakuMaskPath.removeListener(
      _onMaskPathChanged,
    ); // 未注册也安全
    if (kDebugMode) {
      debugPrint(
        '[PlDanmaku] dispose state=${identityHashCode(this)} cid=${widget.config.cid}',
      );
    }
    playerController
      ..danmakuClock.removeListener(_sync)
      ..removeStatusListener(playerListener);
    _visibility();
    if (_scheduled case final id?) {
      WidgetsBinding.instance.cancelFrameCallbackWithId(id);
    }
    _plDanmakuController.dispose();
    if (identical(playerController.danmakuController, _controller)) {
      playerController.danmakuController = null;
    }
    _controller = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final option = DanmakuOptions.get(
      notFullscreen: widget.config.notFullscreen,
      speed: playerController.playbackSpeed,
    );
    return DanmakuScreen<DanmakuExtra>(
      createdController: (e) {
        if (kDebugMode) {
          debugPrint(
            '[PlDanmaku] created canvas controller state=${identityHashCode(this)} '
            'cid=${widget.config.cid} controller=${identityHashCode(e)}',
          );
        }
        playerController.danmakuController = _controller = e;
        _refresh();
        if (!widget.config.isPipMode) {
          e.setMask(playerController.danmakuMaskPath.value);
        }
      },
      option: option,
      size: widget.config.size,
    );
  }
}
