import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/window.dart';
import 'package:pilinarafuture/features/player/presentation/window_transition.dart';
import 'package:pilinarafuture/features/player/presentation/window_video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/services/route_stack_observer.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class LivePipOverlayService {
  static OverlayEntry? _overlayEntry;
  static bool _isInPipMode = false;
  static bool isVertical = false;
  static final Signal<bool> _isNativePip = signal(false);
  static bool get isNativePip => _isNativePip.value;
  static set isNativePip(bool value) => _isNativePip.value = value;
  static String? _currentLiveHeroTag;
  static int? _currentRoomId;

  /// 直播小窗过渡动画协调器(与视频小窗各自独立)
  static final PipTransitionCoordinator transition = PipTransitionCoordinator()
    ..onRestoreFinished = _finalizeRestore;

  // 恢复握手完成:执行与旧路径相同的非销毁式关闭,只是从"恢复页 initState
  // 瞬时执行"推迟到了此刻
  static void _finalizeRestore() {
    stopLivePip(callOnClose: false, immediate: true);
  }

  static VoidCallback? _onCloseCallback;
  static VoidCallback? _onReturnCallback;

  static String? get currentHeroTag => _currentLiveHeroTag;
  static int? get currentRoomId => _currentRoomId;

  static Object? _owner;
  static void Function(bool detached)? _releaseRoom;
  static PlPlayerController? _savedPlayerController;

  /// 当前直播小窗是否来自 Pop 收起（原直播页已离开路由栈，小窗独立持有其 +1 播放器计数）。
  /// Push 收起时原直播页仍在路由栈内自行持有计数，此标志为 false。
  static bool _isFromPop = false;
  static bool get isFromPop => _isFromPop;

  /// 消费并返回 [isFromPop]：恢复或抢占直播小窗时调用，确保 +1 计数仅释放一次。
  static bool consumeFromPop() {
    final value = _isFromPop;
    _isFromPop = false;
    return value;
  }

  /// 当前直播小窗是否属于指定控制器。
  static bool isCurrentOwner(Object controller) =>
      _isInPipMode && identical(_owner, controller);

  /// 当 Push 收起产生直播小窗的原直播页被强行移出栈时，将其持有的 +1 计数转交给小窗。
  static void adoptDetachedOwnerRef(Object controller) {
    if (isCurrentOwner(controller)) {
      _isFromPop = true;
    }
  }

  static void _setSystemAutoPipEnabled(
    PlPlayerController? plPlayerController,
    bool enabled,
  ) {
    // 1. 基础条件判断
    if (!PlatformUtils.isAndroid ||
        plPlayerController == null ||
        !plPlayerController.autoPiP ||
        !Pref.enableInAppPipToSystemPip) {
      return;
    }

    if (DeviceUtils.sdkInt >= 31) {
      if (enabled) {
        plPlayerController.enterPip(autoEnter: true);
      } else {
        plPlayerController.disableAutoEnterPip();
      }
    }
  }

  static bool get isInPipMode => _isInPipMode;

  /// A pushed page still owns its reference. A popped page has transferred
  /// its reference here. Only a same-room restore can reuse the latter.
  /// The receiving page balances that reference after acquiring the player.
  static bool handoff({bool restoringRoom = false}) {
    if (!_isInPipMode) return false;
    if (_owner == null) {
      // A second navigation can interrupt the first destination's restore.
      if (!restoringRoom) stopLivePip(callOnClose: false, immediate: true);
      return false;
    }
    final detached = consumeFromPop();
    final player = _savedPlayerController;
    final release = _releaseRoom;
    _owner = null;
    _releaseRoom = null;
    _onCloseCallback = null;
    _onReturnCallback = null;
    try {
      release?.call(detached);
    } finally {
      if (!restoringRoom || transition.phase != PipPhase.restoring) {
        stopLivePip(callOnClose: false, immediate: true);
      }
      if (!restoringRoom && player != null) {
        if (detached) player.dispose();
        if (player.isLive && player.videoPlayerController != null) {
          player.pause();
        }
      }
    }
    return restoringRoom && detached;
  }

  static void startLivePip({
    required BuildContext context,
    required String heroTag,
    required int roomId,
    required PlPlayerController plPlayerController,
    VoidCallback? onClose,
    VoidCallback? onReturn,
    required Object controller,
    void Function(bool detached)? releaseRoom,
    Future<void> Function()? refresh,
    Rect? sourceRect,
    bool fromPop = false,
  }) {
    if (_isInPipMode) {
      stopLivePip(callOnClose: true, immediate: true);
    }

    _isInPipMode = true;
    _isFromPop = fromPop;
    // 收起动画:从页面播放器矩形缩至小窗;sourceRect 为空时直接以活跃态出现
    transition.beginEnter(sourceRect: sourceRect);
    isVertical = plPlayerController.isVertical;
    _currentLiveHeroTag = heroTag;
    _currentRoomId = roomId;
    _onCloseCallback = onClose;
    _onReturnCallback = onReturn;
    _owner = controller;
    _releaseRoom = releaseRoom;
    _savedPlayerController = plPlayerController;

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    late final OverlayEntry entry;
    _overlayEntry = entry = OverlayEntry(
      builder: (context) => PipWindow(
        transition: transition,
        isVertical: isVertical,
        nativePip: _isNativePip,
        onDispose: () {
          if (identical(_overlayEntry, entry)) {
            _onCloseCallback = null;
            _onReturnCallback = null;
          }
        },
        player: () => plPlayerController,
        videoPlayerBuilder: (_, _, _) => PipMiniVideoContent(
          plPlayerController: plPlayerController,
          transition: transition,
        ),
        onRefresh: () async {
          if (identical(_overlayEntry, entry) && isCurrentOwner(controller)) {
            await refresh?.call();
          }
        },
        onClose: () {
          if (!identical(_overlayEntry, entry) || !isCurrentOwner(controller)) {
            return;
          }
          stopLivePip(callOnClose: true, immediate: true);
        },
        onTapToReturn: () {
          // 归位相位启动:overlay 保留并飞向页面,导航由回调负责,
          // 引用统一由握手完成后的 _finalizeRestore(stopLivePip)清理
          if (!identical(_overlayEntry, entry) ||
              !isCurrentOwner(controller) ||
              !transition.beginRestore()) {
            return;
          }
          _onReturnCallback?.call();
        },
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_isInPipMode || !identical(_overlayEntry, entry)) return;
      try {
        if (overlay == null || !overlay.mounted) {
          throw StateError('The mini player lost its overlay');
        }
        overlay.insert(entry);

        // 允许应用内小窗继续使用 Auto-PiP 手势
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!_isInPipMode || !identical(_overlayEntry, entry)) return;
          _setSystemAutoPipEnabled(plPlayerController, true);
        });
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error inserting live pip overlay: $e');
        }
        SmartDialog.showToast(
          tr('services.live_pip_overlay_service.showtoast_cf31038d', [e]),
        );
        _setSystemAutoPipEnabled(plPlayerController, false);

        // 完整清理所有状态
        _isInPipMode = false;
        _isFromPop = false;
        transition.reset();
        _currentLiveHeroTag = null;
        _currentRoomId = null;
        _overlayEntry = null;
        _owner = null;
        _releaseRoom = null;
        _onCloseCallback = null;
        _onReturnCallback = null;
        _savedPlayerController = null;

        // 通知调用者失败
        onClose?.call();
      }
    });
  }

  static void stopLivePip({bool callOnClose = true, bool immediate = false}) {
    if (!_isInPipMode && _overlayEntry == null) {
      return;
    }

    _isInPipMode = false;
    _isFromPop = false;
    // 瞬时关闭/握手 finalize 一律复位相位机;若页面此后才上报 attach,
    // 协调器会立即回调防止其停留在透明占位
    transition.reset();
    // isNativePip 是 响应式状态 变量，不能在 build 阶段（如 initState）同步修改，
    // 否则会触发 订阅组件 rebuild 导致 "setState during build" 错误
    WidgetsBinding.instance.addPostFrameCallback((_) {
      isNativePip = false;
    });
    _currentLiveHeroTag = null;
    _currentRoomId = null;

    final closeCallback = callOnClose ? _onCloseCallback : null;
    final playerController = _savedPlayerController;

    _onCloseCallback = null;
    _onReturnCallback = null;
    _owner = null;
    _releaseRoom = null;
    _savedPlayerController = null;

    final overlayToRemove = _overlayEntry;
    _overlayEntry = null;

    // 小窗结束后，仅在视频/直播详情页中保留系统 Auto-PiP，其余场景立即关闭防止误触发
    final keepAutoPip = routeStackObserver.currentPage.isPlayback;
    _setSystemAutoPipEnabled(playerController, keepAutoPip);

    void removeAndCallback() {
      try {
        overlayToRemove?.remove();
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error removing live pip overlay: $e');
        }
      }
      closeCallback?.call();
    }

    if (immediate) {
      removeAndCallback();
    } else {
      Future.delayed(const Duration(milliseconds: 300), removeAndCallback);
    }

    // 如果需要清理，先停止播放器
    if (callOnClose && playerController != null) {
      try {
        // 停止播放但不 dispose，因为其他地方可能还在使用
        playerController.pause();
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error pausing player: $e');
        }
      }
    }
  }

  static bool isCurrentLiveRoom(int roomId) {
    return _isInPipMode && _currentRoomId == roomId;
  }
}
