import 'dart:async';
import 'dart:io' show exit;
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:flutter/services.dart'
    show KeyDownEvent, KeyUpEvent, LogicalKeyboardKey, HardwareKeyboard;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/application/key_hold.dart';
import 'package:pilinarafuture/features/video/presentation/triple_press.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/view/screenshot.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/settings/settings.dart';

typedef VideoShortcuts = ({
  ValueChanged<BuildContext> coin,
  VoidCallback favorite,
  VoidCallback watchLater,
  ValueChanged<BuildContext>? follow,
  ValueGetter<bool> previous,
  ValueGetter<bool> next,
});

class PlayerFocus extends StatefulWidget {
  const PlayerFocus({
    super.key,
    required this.child,
    required this.plPlayerController,
    this.shortcuts,
    required this.onSendDanmaku,
    this.canPlay,
    this.onSkipSegment,
    this.onRefresh,
    this.focusNode,
  });

  final Widget child;
  final PlPlayerController plPlayerController;
  final VideoShortcuts? shortcuts;
  final VoidCallback onSendDanmaku;
  final ValueGetter<bool>? canPlay;
  final ValueGetter<bool>? onSkipSegment;
  final VoidCallback? onRefresh;

  /// 外部持有的焦点节点：供页面在点击/悬停视频区时抢回焦点（恢复方向键音量控制）
  final FocusNode? focusNode;

  @override
  State<PlayerFocus> createState() => _PlayerFocusState();
}

class _PlayerFocusState extends State<PlayerFocus> with WidgetsBindingObserver {
  PlPlayerController get plPlayerController => widget.plPlayerController;
  PlayerKeyHold get _hold => plPlayerController.keyHold;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didUpdateWidget(PlayerFocus oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.plPlayerController, plPlayerController) ||
        oldWidget.focusNode != widget.focusNode) {
      oldWidget.plPlayerController.keyHold.cancel(this);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _hold.cancel(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hold.cancel(this);
    super.dispose();
  }

  static bool _shouldHandle(LogicalKeyboardKey logicalKey) {
    return logicalKey == LogicalKeyboardKey.tab ||
        logicalKey == LogicalKeyboardKey.arrowLeft ||
        logicalKey == LogicalKeyboardKey.arrowRight ||
        logicalKey == LogicalKeyboardKey.arrowUp ||
        logicalKey == LogicalKeyboardKey.arrowDown;
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: widget.focusNode,
      onFocusChange: (focused) {
        if (!focused) _hold.cancel(this);
      },
      autofocus: true,
      onKeyEvent: (node, event) {
        final handled = _handleKey(context, event);
        if (handled || _shouldHandle(event.logicalKey)) {
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: widget.child,
    );
  }

  bool get isFullScreen => plPlayerController.isFullScreen.value;
  bool get hasPlayer => plPlayerController.videoPlayerController != null;

  void _setVolume({required bool isIncrease}) {
    final volume = isIncrease
        ? math.min(
            plPlayerController.maxVolume,
            plPlayerController.volume.value + 0.1,
          )
        : math.max(0.0, plPlayerController.volume.value - 0.1);
    plPlayerController.setVolume(volume);
  }

  void _stepPlaybackSpeed({required bool isIncrease}) {
    final speed = plPlayerController.playbackSpeed;
    final speedList = plPlayerController.speedList;
    final newSpeed = isIncrease
        ? speedList.where((e) => e > speed).minOrNull
        : speedList.where((e) => e < speed).maxOrNull;
    if (newSpeed != null) {
      plPlayerController.setPlaybackSpeed(newSpeed);
    }
    SmartDialog.showToast(
      tr('pages.video.widgets.player_focus.showtoast_cb0f338c', [
        newSpeed ?? speed,
      ]),
    );
  }

  void _rewind(LogicalKeyboardKey key) {
    final player = plPlayerController;
    if (!hasPlayer || player.isSeeking.value) return;
    player
      ..hidePreviewIfNeeded()
      ..seekPosition.value = player.position.value;
    var previewing = false;
    _hold.begin(
      this,
      key,
      timer: Timer.periodic(const Duration(milliseconds: 200), (_) {
        previewing = true;
        player.multiBackwardStart();
      }),
      end: (reason) {
        if (reason == KeyEnd.released && player.videoPlayerController != null) {
          player.multiBackwardEnd();
        } else if (previewing) {
          player.isSeeking.value = false;
        }
      },
    );
  }

  void _forward(LogicalKeyboardKey key) {
    final player = plPlayerController;
    if (!hasPlayer || player.longPressStatus.value) return;
    var accelerated = false;
    _hold.begin(
      this,
      key,
      timer: Timer(const Duration(milliseconds: 200), () {
        if (!hasPlayer || player.longPressStatus.value) return;
        player.setLongPressStatus(true);
        accelerated = player.longPressStatus.value;
      }),
      end: (reason) {
        if (reason == KeyEnd.sourceChanged) return;
        if (accelerated) {
          player.setLongPressStatus(
            false,
            isCancel: reason == KeyEnd.interrupted,
          );
        } else if (reason == KeyEnd.released &&
            player.videoPlayerController != null &&
            !player.longPressStatus.value) {
          player.onForward(player.fastForwardDuration);
        }
      },
    );
  }

  bool _handleKey(BuildContext context, KeyEvent event) {
    if (plPlayerController.editingFullscreenLayout) {
      _hold.cancel(this);
      return false;
    }
    final key = event.logicalKey;
    final isKeyQ = key == LogicalKeyboardKey.keyQ;
    final reaction = isKeyQ || key == LogicalKeyboardKey.keyR;
    if (event is KeyUpEvent) _hold.release(this, key);
    if (event is! KeyDownEvent) return reaction;

    if (reaction || _shouldHandle(key) && key != LogicalKeyboardKey.tab) {
      _hold.cancel();
    }
    if (reaction) {
      if (HardwareKeyboard.instance.isMetaPressed) {
        if (isKeyQ && PlatformUtils.isMacOS) exit(0);
        return true;
      }
      if (plPlayerController.isLive) {
        widget.onRefresh?.call();
      } else {
        final press = context.readFeature<TripleInput>()..start();
        _hold.begin(
          this,
          key,
          end: (reason) => press.end(isKeyQ && reason == KeyEnd.released),
        );
      }
      return true;
    }
    context.maybeReadFeature<TripleInput>()?.end();
    final isArrowUp = key == LogicalKeyboardKey.arrowUp;
    if (isArrowUp || key == LogicalKeyboardKey.arrowDown) {
      if (hasPlayer) {
        _setVolume(isIncrease: isArrowUp);
        _hold.begin(
          this,
          key,
          timer: Timer.periodic(
            const Duration(milliseconds: 150),
            (_) => _setVolume(isIncrease: isArrowUp),
          ),
        );
      }
      return true;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.arrowRight) {
      if (!plPlayerController.isLive) {
        if (key == LogicalKeyboardKey.arrowLeft) {
          _rewind(key);
        } else {
          _forward(key);
        }
      }
      return true;
    }

    switch (key) {
      case LogicalKeyboardKey.space:
        if (plPlayerController.isLive || (widget.canPlay?.call() ?? true)) {
          if (hasPlayer) {
            plPlayerController.onDoubleTapCenter();
          }
        }
        return true;

      case LogicalKeyboardKey.keyF:
        final isFullScreen = this.isFullScreen;
        if (isFullScreen && plPlayerController.controlsLock.value) {
          plPlayerController
            ..controlsLock.value = false
            ..showControls.value = false;
        }
        plPlayerController.triggerFullScreen(
          status: !isFullScreen,
          inAppFullScreen: HardwareKeyboard.instance.isShiftPressed,
        );
        return true;

      case LogicalKeyboardKey.keyD:
        final newVal = !plPlayerController.enableShowDanmakuAdaptive.value;
        plPlayerController.enableShowDanmakuAdaptive.value = newVal;
        if (!plPlayerController.tempPlayerConf) {
          prefs.write(
            (plPlayerController.isLive
                    ? K.enableShowLiveDanmaku
                    : K.enableShowDanmaku)
                .to(newVal),
          );
        }
        return true;

      case LogicalKeyboardKey.keyP:
        if (PlatformUtils.isDesktop && hasPlayer && !isFullScreen) {
          plPlayerController
            ..toggleDesktopPip()
            ..controlsLock.value = false
            ..showControls.value = false;
        }
        return true;

      case LogicalKeyboardKey.keyM:
        if (hasPlayer) {
          final isMuted = !plPlayerController.isMuted;
          plPlayerController.sound.setVolume(
            isMuted ? 0 : plPlayerController.volume.value,
          );
          plPlayerController.isMuted = isMuted;
          SmartDialog.showToast(
            isMuted ? tr('player.muted') : tr('player.unmuted'),
          );
        }
        return true;

      case LogicalKeyboardKey.keyS:
        if (hasPlayer && isFullScreen) {
          plPlayerController.takeScreenshot(context);
        }
        return true;

      case LogicalKeyboardKey.keyL:
        if (isFullScreen || plPlayerController.isDesktopPip) {
          plPlayerController.onLockControl(
            !plPlayerController.controlsLock.value,
          );
        }
        return true;

      case LogicalKeyboardKey.enter:
        if (widget.onSkipSegment?.call() ?? false) {
          return true;
        }
        widget.onSendDanmaku();
        return true;
    }

    if (!plPlayerController.isLive) {
      final isDigit1 = key == LogicalKeyboardKey.digit1;
      if (isDigit1 || key == LogicalKeyboardKey.digit2) {
        if (HardwareKeyboard.instance.isShiftPressed && hasPlayer) {
          final speed = isDigit1 ? 1.0 : 2.0;
          // 无条件走手动调速：锁定态下即使速度相同也需要解除锁定
          plPlayerController.setManualPlaybackSpeed(speed);
          SmartDialog.showToast(
            tr('pages.video.widgets.player_focus.showtoast_cb0f338c', [
              speed,
            ]),
          );
        }
        return true;
      }

      switch (key) {
        case LogicalKeyboardKey.keyW:
          if (HardwareKeyboard.instance.isMetaPressed) {
            return true;
          }
          widget.shortcuts?.coin(context);
          return true;

        case LogicalKeyboardKey.keyE:
          widget.shortcuts?.favorite();
          return true;

        case LogicalKeyboardKey.keyT || LogicalKeyboardKey.keyV:
          widget.shortcuts?.watchLater();
          return true;

        case LogicalKeyboardKey.keyG:
          widget.shortcuts?.follow?.call(context);
          return true;

        case LogicalKeyboardKey.bracketLeft:
          if (widget.shortcuts?.previous() == false) {
            SmartDialog.showToast(
              tr('pages.video.widgets.player_focus.showtoast_541c9647'),
            );
          }
          return true;

        case LogicalKeyboardKey.bracketRight:
          if (widget.shortcuts?.next() == false) {
            SmartDialog.showToast(
              tr('pages.video.widgets.player_focus.showtoast_ae2523c9'),
            );
          }
          return true;

        case LogicalKeyboardKey.comma || LogicalKeyboardKey.period:
          if (hasPlayer && !plPlayerController.longPressStatus.value) {
            _stepPlaybackSpeed(isIncrease: key == LogicalKeyboardKey.period);
          }
          return true;
      }
    }

    return false;
  }
}
