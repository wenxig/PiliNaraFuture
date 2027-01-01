import 'dart:convert';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';
import 'package:pilinarafuture/models/danmaku/segment.dart';
import 'package:pilinarafuture/pages/danmaku/controller.dart';
import 'package:pilinarafuture/pages/danmaku/featured_overlay.dart';
import 'package:pilinarafuture/pages/danmaku/full_playback.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/utils/danmaku_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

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
    builder: (_) => playerController.fullDanmaku.value
        ? (playerController.enableShowDanmaku.value
              ? Opacity(
                  opacity: playerController.danmakuOpacity.value,
                  child: FullDanmakuPlayback(
                    key: ValueKey((playerController, cid, isFileSource)),
                    player: playerController,
                    cid: cid,
                    file: isFileSource,
                    size: size,
                    notFullscreen: notFullscreen,
                    revision: playerController.fullDanmakuSettings.value,
                  ),
                )
              : const SizedBox.shrink())
        : _InteractiveDanmaku(
            this,
            key: ValueKey(playerController.danmakuMergeRevision.value),
          ),
  );

  bool get notFullscreen => !isFullScreen || isPipMode;
}

class _InteractiveDanmaku extends StatefulWidget {
  const _InteractiveDanmaku(this.config, {super.key});
  final PlDanmaku config;
  @override
  State<_InteractiveDanmaku> createState() => _PlDanmakuState();
}

class _PlDanmakuState extends State<_InteractiveDanmaku> {
  PlPlayerController get playerController => widget.config.playerController;

  late final PlDanmakuController _plDanmakuController;
  DanmakuController<DanmakuExtra>? _controller;
  int latestAddedPosition = -1;
  bool _loggedEarlySpecialDanmaku = false;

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
    );
    if (playerController.enableShowDanmaku.value) {
      if (widget.config.isFileSource) {
        _plDanmakuController.initFileDmIfNeeded();
      } else {
        _plDanmakuController.scheduleInitialSegment(
          DanmakuSegment.indexAt(playerController.positionInMilliseconds),
        );
      }
    }
    playerController
      ..addStatusListener(playerListener)
      ..addPositionListener(videoPositionListen);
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

  // 播放器状态监听
  void playerListener(PlayerStatus status) {
    if (_controller case final controller?) {
      if (status.isPlaying) {
        controller.resume();
      } else {
        controller.pause();
      }
    }
  }

  @pragma('vm:notify-debugger-on-exception')
  void videoPositionListen(Duration position) {
    if (_controller == null || !playerController.enableShowDanmaku.value) {
      return;
    }

    if (!playerController.showDanmaku && !widget.config.isPipMode) {
      return;
    }

    if (!playerController.playerStatus.isPlaying) {
      return;
    }

    int currentPosition = position.inMilliseconds;
    currentPosition -= currentPosition % 100; //取整百的毫秒数
    if (currentPosition == latestAddedPosition) {
      return;
    }
    latestAddedPosition = currentPosition;

    List<DanmakuElem>? currentDanmakuList = _plDanmakuController
        .getCurrentDanmaku(currentPosition);
    if (currentDanmakuList != null) {
      final blockColorful = DanmakuOptions.blockColorful;
      final danmakuWeight = DanmakuOptions.danmakuWeight;
      final filters = playerController.filters;
      final filterEnabled =
          DanmakuOptions.danmakuFilterEnabled && !filters.isEmpty;
      for (DanmakuElem e in currentDanmakuList) {
        if (e.weight < danmakuWeight) continue;
        if (filterEnabled && !e.isSelf && filters.remove(e)) continue;
        if (e.mode == 7) {
          if (kDebugMode &&
              !_loggedEarlySpecialDanmaku &&
              currentPosition <= 10000) {
            _loggedEarlySpecialDanmaku = true;
            debugPrint(
              '[PlDanmaku] early special danmaku state=${identityHashCode(this)} '
              'cid=${widget.config.cid} position=$currentPosition progress=${e.progress} '
              'mode=${e.mode} contentLength=${e.content.length}',
            );
          }
          try {
            _controller!.addDanmaku(
              SpecialDanmakuContentItem.fromList(
                DmUtils.decimalToColor(e.color),
                e.fontsize.toDouble(),
                jsonDecode(e.content.replaceAll('\n', '\\n')),
                extra: _plDanmakuController.metadataFor(e),
              ),
            );
          } catch (_) {}
        } else {
          final displayCount = e.count > Pref.mergeDanmakuMarkThreshold
              ? e.count
              : null;
          final preferredCountPosition =
              switch (Pref.mergeDanmakuMarkPosition) {
                0 => DanmakuCountPosition.hidden,
                2 => DanmakuCountPosition.tail,
                _ => DanmakuCountPosition.head,
              };
          final countPosition = displayCount == null
              ? DanmakuCountPosition.hidden
              : preferredCountPosition;
          _controller!.addDanmaku(
            DanmakuContentItem(
              e.content,
              color: blockColorful
                  ? Colors.white
                  : DmUtils.decimalToColor(e.color),
              type: DmUtils.getPosition(e.mode),
              isColorful:
                  playerController.showVipDanmaku &&
                  e.colorful == DmColorfulType.VipGradualColor,
              count: displayCount,
              countPosition: countPosition,
              isSmall: e.fontsize == smallDanmakuFontSize,
              fontScale: _plDanmakuController.fontScaleFor(e.count),
              selfSend: e.isSelf,
              extra: _plDanmakuController.metadataFor(e),
            ),
          );
        }
      }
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
      ..removePositionListener(videoPositionListen)
      ..removeStatusListener(playerListener);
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
    return SignalBuilder(
      builder: (_) => AnimatedOpacity(
        curve: AppMotion.out,
        opacity: playerController.enableShowDanmaku.value
            ? playerController.danmakuOpacity.value
            : 0,
        duration: AppMotion.duration(context, AppMotion.instant),
        child: Stack(
          children: [
            DanmakuScreen<DanmakuExtra>(
              createdController: (e) {
                if (kDebugMode) {
                  debugPrint(
                    '[PlDanmaku] created canvas controller state=${identityHashCode(this)} '
                    'cid=${widget.config.cid} controller=${identityHashCode(e)}',
                  );
                }
                playerController.danmakuController = _controller = e;
                if (!widget.config.isPipMode) {
                  e.setMask(playerController.danmakuMaskPath.value);
                }
              },
              option: option,
              size: widget.config.size,
            ),
            if (widget.config.aid case final aid?
                when !widget.config.isFileSource &&
                    !widget.config.isPipMode &&
                    playerController.enableShowDanmaku.value &&
                    playerController.danmakuOpacity.value > 0)
              Positioned.fill(
                child: FeaturedDanmakuOverlay(
                  aid: aid,
                  cid: widget.config.cid,
                  player: playerController,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
