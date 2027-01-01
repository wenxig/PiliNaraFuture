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
import 'package:pilinarafuture/settings/danmaku_merge.dart';
import 'package:pilinarafuture/settings/projection.dart';
import 'package:pilinarafuture/utils/danmaku_utils.dart';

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
      widget.options.rules,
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
    if (_controller == null ||
        !playerController.enableShowDanmaku.value ||
        (!playerController.showDanmaku && !widget.config.isPipMode)) {
      _plDanmakuController.suspend();
      return;
    }
    if (!playerController.playerStatus.isPlaying) return;
    final currentPosition = position.inMilliseconds;
    List<DanmakuElem>? currentDanmakuList = _plDanmakuController
        .getCurrentDanmaku(currentPosition);
    if (currentDanmakuList != null) {
      final blockColorful = DanmakuOptions.blockColorful;
      final danmakuWeight = DanmakuOptions.danmakuWeight;
      final filters = playerController.filters;
      final filterEnabled =
          DanmakuOptions.danmakuFilterEnabled && !filters.isEmpty;
      final style = widget.options.style;
      final preferredCountPosition = switch (style.position) {
        0 => DanmakuCountPosition.hidden,
        2 => DanmakuCountPosition.tail,
        _ => DanmakuCountPosition.head,
      };
      for (DanmakuElem e in currentDanmakuList) {
        if (e.weight < danmakuWeight) continue;
        if (filterEnabled && !e.isSelf && filters.remove(e)) continue;
        final metadata = _plDanmakuController.metadataFor(e);
        if (metadata.recalled) continue;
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
                extra: metadata,
              ),
            );
          } catch (_) {}
        } else {
          final displayCount = style.displayCount(e.count);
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
              fontScale: style.fontScaleFor(e.count),
              selfSend: e.isSelf,
              extra: metadata,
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
    return DanmakuScreen<DanmakuExtra>(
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
    );
  }
}
