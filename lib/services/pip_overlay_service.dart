import 'package:pilinarafuture/router/navigation.dart';

import 'dart:async';

import 'package:pilinarafuture/utils/platform_utils.dart';

import 'package:pilinarafuture/common/widgets/pip_window.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/services/pip_transition_coordinator.dart';
import 'package:pilinarafuture/services/route_stack_observer.dart';
import 'package:pilinarafuture/services/service_locator.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';

class VideoStackManager {
  static int _videoPageCount = 0;

  static void increment() {
    _videoPageCount++;
    _log('increment: count = $_videoPageCount');
  }

  static void decrement() {
    if (_videoPageCount > 0) {
      _videoPageCount--;
      _log('decrement: count = $_videoPageCount');
    }
  }

  static int getCount() => _videoPageCount;

  static bool isReturningToVideo() {
    final result = _videoPageCount > 1;
    if (result) {
      _log('isReturningToVideo check: true (count = $_videoPageCount)');
    }
    return result;
  }

  static void _log(String msg) {
    if (!kDebugMode) return;
    logger.i('[VideoStackManager] $msg');
  }
}

class PipOverlayService {
  static bool isVertical = false;

  static OverlayEntry? _overlayEntry;
  static bool isInPipMode = false;
  static final RxBool _isNativePip = false.obs;
  static bool get isNativePip => _isNativePip.value;
  static set isNativePip(bool value) => _isNativePip.value = value;

  /// 小窗过渡动画协调器(收起/展开的相位机与恢复握手)
  static final PipTransitionCoordinator transition = PipTransitionCoordinator()
    ..onRestoreFinished = _finalizeRestore;

  // 恢复握手完成:执行与旧路径完全相同的非销毁式关闭(清引用/移除 overlay/
  // 同步 auto-PiP),只是从"恢复页 initState 瞬时执行"推迟到了此刻。
  // 传入当前 saved key 使 shouldResetState=false;控制器所有权已由恢复页面
  // 接管,不释放 owner
  static void _finalizeRestore() {
    stopPip(
      callOnClose: false,
      immediate: true,
      targetContextKey: _savedVideoContextKey,
    );
  }

  static VoidCallback? _onCloseCallback;
  static VoidCallback? _onTapToReturnCallback;

  static void onTapToReturn() {
    final callback = _onTapToReturnCallback;
    _onCloseCallback = null;
    _onTapToReturnCallback = null;
    callback?.call();
  }

  // 保存控制器引用，防止被 GC
  static dynamic _savedController;
  static PlPlayerController? _savedPlayerController;
  static String? _savedVideoContextKey;
  static String? get savedVideoContextKey => _savedVideoContextKey;
  static final Map<String, dynamic> _savedControllers = {};

  static bool isVideoLikeRoute(String route) {
    return route.startsWith('/video') || route.startsWith('/liveRoom');
  }

  /// 静默移除 [context] 所在路由正下方连续的视频/直播播放页，返回移除数量。
  /// 手动进小窗前调用：这些页面若留在栈内，当前页 pop 后会作为新顶层收到
  /// didPopNext，发现小窗里不是自己的内容而把小窗关掉。removeRoute 只发
  /// didRemove，RouteObserver 不会据此触发 didPopNext；被移除的页面按普通
  /// 离栈语义 dispose（下一帧），最终由小窗独占播放器。
  /// 这里是破坏性删除，用精确路由名而非 isVideoLikeRoute 的前缀匹配：
  /// /videoWeb（UP 主投稿页）等同前缀的非播放页不能被误删
  static int removeNestedVideoLikeRoutesBelow(BuildContext context) {
    final navigator = Get.key.currentState;
    final current = ModalRoute.of(context);
    if (navigator == null || current == null) {
      return 0;
    }
    final nested = routeStackObserver.routesBelowWhile(
      current,
      (route) => AppNavigation.isPlayback(route.settings),
    );
    for (final route in nested) {
      nav.detach(route.settings);
      navigator.removeRoute(route);
    }
    if (kDebugMode && nested.isNotEmpty) {
      debugPrint('[PiP] Removed ${nested.length} nested video/live routes');
    }
    return nested.length;
  }

  /// 等待布局落定：[isReady] 成立即返回，超时则不再等。
  /// 退出全屏后设备转屏由 OS 异步完成，MediaQuery（isPortrait/尺寸）要再过
  /// 若干帧才更新；此时立即判定可 pop 状态或量取源矩形会拿到全屏时的旧值。
  /// 超时后由调用方按当前状态决定（该拒绝就拒绝）
  ///
  /// 用时间而非帧数设限：转屏耗时与显示刷新率无关，高刷屏上同样的帧数
  /// 只有几分之一的时间，按帧计会提前放弃
  static Future<void> awaitLayoutSettled(
    bool Function() isReady, {
    Duration timeout = const Duration(milliseconds: 600),
  }) async {
    // 至少等一帧：退出全屏的状态变更在下一帧才重新布局，此刻量取的矩形
    // 仍是全屏几何；即使 isReady 立刻为真也要让这一帧过去
    await WidgetsBinding.instance.endOfFrame;
    final stopwatch = Stopwatch()..start();
    while (!isReady() && stopwatch.elapsed < timeout) {
      await WidgetsBinding.instance.endOfFrame;
    }
  }

  static void _setEnteringPipFlag(dynamic controller, bool value) {
    try {
      controller.isEnteringPip = value;
    } catch (_) {}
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

  // 释放小窗持有的旧视频页 owner。只能由 stopPip 在清空静态引用前捕获参数后
  // 调用（releaseSavedOwner 标志），避免调用方在 stopPip 之后读取已清空的引用
  // 导致释放静默失效。
  // disposePlayer 语义：owner 页面已离开路由栈（如从列表点开新视频）才允许
  // dispose；owner 仍在栈内（链式进入新视频/直播，稍后会返回恢复）只能暂停——
  // dispose 会消耗 owner 页面持有的 _playerCount 计数，导致后续页面 dispose 时
  // 计数归零、误销毁下层页面正在复用的播放器实例
  static void _releaseSavedVideoOwner({
    required VideoDetailController controller,
    required PlPlayerController? player,
    required bool disposePlayer,
  }) {
    controller
      ..isEnteringPip = false
      ..cancelBlockListener();

    if (player != null) {
      controller.makeHeartBeat();
      if (disposePlayer) {
        videoPlayerServiceHandler?.onVideoDetailDispose(controller.heroTag);
        player.dispose();
      } else {
        player.pause();
      }
    }
  }

  static String _keyPart(Object? value) => value?.toString() ?? '';

  static String? buildVideoContextKey({
    Object? videoType,
    Object? bvid,
    Object? cid,
    Object? epId,
    Object? seasonId,
  }) {
    if (bvid == null &&
        cid == null &&
        epId == null &&
        seasonId == null &&
        videoType == null) {
      return null;
    }
    return [
      _keyPart(videoType),
      _keyPart(bvid),
      _keyPart(cid),
      _keyPart(epId),
      _keyPart(seasonId),
    ].join('|');
  }

  static String? contextKeyFromArgs(Map? args) {
    if (args == null) {
      return null;
    }
    return buildVideoContextKey(
      videoType: args['videoType'],
      bvid: args['bvid'],
      cid: args['cid'],
      epId: args['epId'],
      seasonId: args['seasonId'],
    );
  }

  static String? _contextKeyFromController(dynamic controller) {
    if (controller is! VideoDetailController) {
      return null;
    }
    return buildVideoContextKey(
      videoType: controller.videoType,
      bvid: controller.bvid,
      cid: controller.cid.value,
      epId: controller.epId,
      seasonId: controller.seasonId,
    );
  }

  static void startPip({
    required BuildContext context,
    required PlPlayerController plPlayerController,
    required Widget Function(bool isNative, double width, double height)
    videoPlayerBuilder,
    VoidCallback? onClose,
    VoidCallback? onTapToReturn,
    dynamic controller,
    Map<String, dynamic>? additionalControllers,
    Rect? sourceRect,
  }) {
    if (isInPipMode) {
      return;
    }

    isInPipMode = true;
    // 收起动画:从页面播放器矩形缩至小窗;sourceRect 为空(量取失败的
    // 兜底路径)时直接以活跃态出现
    transition.beginEnter(sourceRect: sourceRect);
    isVertical = false;
    if (controller is VideoDetailController) {
      isVertical = controller.isVertical.value;
    }

    _onCloseCallback = onClose;
    _onTapToReturnCallback = onTapToReturn;
    _savedController = controller;
    _savedPlayerController = plPlayerController;
    _savedVideoContextKey = _contextKeyFromController(controller);
    if (additionalControllers != null) {
      _savedControllers.addAll(additionalControllers);
    }

    late final OverlayEntry entry;
    _overlayEntry = entry = OverlayEntry(
      builder: (context) => PipWindow(
        transition: transition,
        isVertical: isVertical,
        nativePip: _isNativePip,
        onDispose: () {
          if (identical(_overlayEntry, entry)) {
            _onCloseCallback = null;
            _onTapToReturnCallback = null;
          }
        },
        player: () =>
            getSavedController<VideoDetailController>()?.plPlayerController,
        videoPlayerBuilder: videoPlayerBuilder,
        onClose: () {
          stopPip(callOnClose: true, immediate: true);
        },
        onTapToReturn: () {
          // 归位相位启动:窗口保持显示并飞向页面,导航由回调负责。
          // 回调不清空——超时回退活跃态后仍可再次展开或关闭,
          // 引用统一由握手完成后的 _finalizeRestore(stopPip)清理
          if (!transition.beginRestore()) {
            return;
          }
          _onTapToReturnCallback?.call();
        },
      ),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      try {
        final overlayContext = Get.overlayContext ?? context;
        Overlay.of(overlayContext).insert(_overlayEntry!);

        // 允许应用内小窗继续使用 Auto-PiP 手势
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!isInPipMode) return;
          _setSystemAutoPipEnabled(plPlayerController, true);
        });
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error inserting pip overlay: $e');
        }
        _setSystemAutoPipEnabled(plPlayerController, false);
        isInPipMode = false;
        transition.reset();
        _overlayEntry = null;
        _savedController = null;
        _savedPlayerController = null;
        _savedVideoContextKey = null;
        _savedControllers.clear();
      }
    });
  }

  static T? getSavedController<T>() => _savedController as T?;

  static T? getAdditionalController<T>(String key) =>
      _savedControllers[key] as T?;

  static void stopPip({
    bool callOnClose = true,
    bool immediate = false,
    bool resetState = true,
    String? targetContextKey,
    bool releaseSavedOwner = false,
    bool disposeSavedOwnerPlayer = true,
  }) {
    if (!isInPipMode && _overlayEntry == null) {
      return;
    }

    final bool shouldResetState = targetContextKey == null
        ? resetState
        : targetContextKey != _savedVideoContextKey;

    if (kDebugMode) {
      debugPrint(
        '[PiP] Stopping PiP mode (immediate: $immediate, callOnClose: $callOnClose, shouldResetState: $shouldResetState, targetContextKey: $targetContextKey, savedContextKey: $_savedVideoContextKey)',
      );
    }

    isInPipMode = false;
    // 瞬时关闭(X 关闭已在窗体侧播完淡出、被其他视频抢占、握手 finalize 等)
    // 一律复位相位机;若页面此后才上报 attach,协调器会立即回调防止其
    // 停留在透明占位
    transition.reset();
    // isNativePip 是 Rx 变量，不能在 build 阶段（如 initState）同步修改，
    // 否则会触发 Obx rebuild 导致 "setState during build" 错误。
    // 延迟到当前帧结束后再更新。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      isNativePip = false;
    });

    final closeCallback = callOnClose ? _onCloseCallback : null;
    final playerController = _savedPlayerController;
    // 静态引用即将被清空，释放 owner 所需的引用必须在此捕获
    final ownerToRelease = releaseSavedOwner ? _savedController : null;
    _onCloseCallback = null;
    _onTapToReturnCallback = null;

    // 清理控制器缓存，防止内存泄漏和状态污染
    if (kDebugMode &&
        (_savedController != null || _savedControllers.isNotEmpty)) {
      debugPrint(
        '[PiP] Clearing cached controllers, resetState: $shouldResetState, targetContextKey: $targetContextKey, savedContextKey: $_savedVideoContextKey',
      );
    }

    // 旧 controller 仍在路由栈内时，不能完整 onClose：
    // TabController/ScrollController 仍会被旧页面再次使用。
    // 若 controller 已由 GetX 关闭，页面已离栈，此时再执行完整清理。
    if (shouldResetState && _savedController is VideoDetailController) {
      final ctrl = _savedController as VideoDetailController;
      ctrl.isEnteringPip = false;
      ctrl.cancelBlockListener();
      if (ctrl.isClosed) {}
      for (final controller in _savedControllers.values) {
        _setEnteringPipFlag(controller, false);
      }
    }

    _savedController = null;
    _savedPlayerController = null;
    _savedVideoContextKey = null;
    _savedControllers.clear();

    final overlayToRemove = _overlayEntry;
    _overlayEntry = null;

    // 小窗结束后，仅在视频/直播详情页中保留系统 Auto-PiP，其余场景立即关闭防止误触发
    final currentRoute = Get.currentRoute;
    final keepAutoPip = isVideoLikeRoute(currentRoute);
    _setSystemAutoPipEnabled(playerController, keepAutoPip);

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

    void removeAndCallback() {
      try {
        overlayToRemove?.remove();
        if (kDebugMode) {
          debugPrint('[PiP] Overlay entry removed successfully');
        }
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error removing pip overlay: $e');
        }
      }
      // overlay 已移除，此时 dispose 播放器不会留下持有失效纹理的窗口
      if (ownerToRelease is VideoDetailController) {
        _releaseSavedVideoOwner(
          controller: ownerToRelease,
          player: playerController,
          disposePlayer: disposeSavedOwnerPlayer,
        );
      }
      closeCallback?.call();
    }

    if (immediate) {
      removeAndCallback();
    } else {
      Future.delayed(const Duration(milliseconds: 300), removeAndCallback);
    }
  }
}
