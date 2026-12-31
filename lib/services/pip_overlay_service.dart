import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/pip_window.dart';
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/reply/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/services/pip_transition_coordinator.dart';
import 'package:pilinarafuture/services/route_stack_observer.dart';
import 'package:pilinarafuture/services/service_locator.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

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
  static final Signal<bool> _isNativePip = signal(false);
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

  /// 当前小窗是否来自 Pop 收起（原视频页已离开路由栈，小窗独立持有其 +1 播放器引用计数）。
  /// Push 收起时原视频页仍在路由栈内自行持有计数，此标志为 false。
  static bool _isFromPop = false;
  static bool get isFromPop => _isFromPop;

  /// 消费并返回 [isFromPop]：恢复页接管小窗所有权时调用，防止恢复飞行期间
  /// 被其他页面抢占时重复 dispose 播放器引用计数。
  static bool consumeFromPop() {
    final value = _isFromPop;
    _isFromPop = false;
    return value;
  }

  /// 当前小窗是否属于指定视频控制器（避免其他无关视频页 dispose 时误判自己正在小窗）。
  static bool isCurrentOwner(Object controller) =>
      isInPipMode && identical(_savedController, controller);

  /// 当 Push 收起产生小窗的原视频页被强行移出路由栈（如 Get.offAll）时，
  /// 将该页面原本持有的 +1 播放器引用计数正式转交给当前活跃小窗，
  /// 避免后续小窗关闭或被抢占时漏掉 dispose。
  static void adoptDetachedOwnerRef(Object controller) {
    if (isCurrentOwner(controller)) {
      _isFromPop = true;
    }
  }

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

  /// 同步复位保活标志并停止所有不触碰 响应式状态 的定时器/流监听（可在 build/initState 阶段安全调用）。
  static void _resetAndStopControllerTimers(
    dynamic savedController,
    Iterable<dynamic> additionalControllers,
  ) {
    if (savedController is VideoDetailController) {
      savedController
        ..isEnteringPip = false
        ..cancelBlockListener()
        ..stopSkipTimer();
    }
    for (final controller in additionalControllers) {
      _setEnteringPipFlag(controller, false);
      if (controller is CommonIntroController) {
        controller.cancelTimer();
      }
    }
  }

  /// 退休已由 GetX 注销（isClosed == true）的旧页面 controller：
  /// 路由 pop 进小窗时 onClose 因 isEnteringPip 跳过了清理，小窗关闭或被抢占后
  /// 在 overlay 移除且脱离 build 阶段后在此补执行完整资源释放。
  /// 旧页面仍在路由栈内（isClosed == false）时绝不销毁，避免破坏其 Tab/ScrollController。
  static void _scheduleDisposeRetiredControllers(
    dynamic savedController,
    List<dynamic> additionalControllers,
  ) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      for (final controller in additionalControllers) {
        if (controller is CommonIntroController && controller.isClosed) {
          controller.disposeAfterPip();
        } else if (controller is VideoReplyController && controller.isClosed) {
          controller.disposeAfterPip();
        }
      }
      if (savedController is VideoDetailController &&
          savedController.isClosed) {
        savedController.disposeAfterPip();
      }
    });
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

  /// 在旧小窗让出共享播放器之前，同步采集最新播放位置并保存离线进度/上报心跳。
  /// 必须在新内容接管共享单例前执行（不能等延迟回调或 post-frame），
  /// 否则旧页面 positionListener 已解绑且共享播放器可能已被新视频/直播覆盖。
  static void _snapshotSavedVideoProgress({
    required VideoDetailController controller,
    required PlPlayerController? player,
  }) {
    if (player == null) return;
    final isSameSource =
        !player.isLive &&
        player.isCurrentVideoSource(
          bvid: controller.bvid,
          cid: controller.cid.value,
        );
    if (isSameSource) {
      controller.playedTime = Duration(
        milliseconds: player.positionInMilliseconds,
      );
      if (controller.isFileSource) {
        controller.cacheLocalProgress();
      }
      controller.makeHeartBeat();
    } else if (controller.isFileSource && controller.playedTime != null) {
      controller.cacheLocalProgress();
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
    bool immediate = true,
    bool progressAlreadySaved = false,
  }) {
    controller
      ..isEnteringPip = false
      ..cancelBlockListener();

    if (player != null) {
      if (!progressAlreadySaved) {
        _snapshotSavedVideoProgress(
          controller: controller,
          player: player,
        );
      }
      final bool isSameVideoOwner =
          !player.isLive &&
          (immediate ||
              player.matchesVideoSource(
                bvid: controller.bvid,
                cid: controller.cid.value,
              ));
      if (disposePlayer) {
        videoPlayerServiceHandler?.onVideoDetailDispose(controller.heroTag);
        player.dispose();
        // 当仍有其他驻栈页持有引用（_playerCount > 1）时，dispose() 仅递减计数
        // 并提前返回，不会销毁底层播放器；若仍属旧视频源，必须显式 pause()，
        // 避免新视频关闭自动播放未抢占播放器时旧声音残留后台。
        if (isSameVideoOwner && player.videoPlayerController != null) {
          player.pause();
        }
      } else if (isSameVideoOwner) {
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
    bool fromPop = false,
  }) {
    if (isInPipMode) {
      return;
    }

    isInPipMode = true;
    _isFromPop = fromPop;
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

    late final OverlayEntry overlayEntry;
    _overlayEntry = overlayEntry = OverlayEntry(
      builder: (context) => PipWindow(
        transition: transition,
        isVertical: isVertical,
        nativePip: _isNativePip,
        onDispose: () {
          if (identical(_overlayEntry, overlayEntry)) {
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
      if (!isInPipMode || !identical(_overlayEntry, overlayEntry)) {
        return;
      }
      try {
        final overlayContext = Get.overlayContext ?? context;
        Overlay.of(overlayContext).insert(overlayEntry);

        // 允许应用内小窗继续使用 Auto-PiP 手势
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!isInPipMode) return;
          _setSystemAutoPipEnabled(plPlayerController, true);
        });
      } catch (e) {
        if (kDebugMode) {
          debugPrint('Error inserting pip overlay: $e');
        }
        final failedController = _savedController;
        final failedPlayer = _savedPlayerController;
        final failedFromPop = _isFromPop;
        final failedAdditional = _savedControllers.values.toList(
          growable: false,
        );
        _resetAndStopControllerTimers(failedController, failedAdditional);
        _setSystemAutoPipEnabled(plPlayerController, false);
        isInPipMode = false;
        _isFromPop = false;
        transition.reset();
        _onCloseCallback = null;
        _onTapToReturnCallback = null;
        _overlayEntry = null;
        _savedController = null;
        _savedPlayerController = null;
        _savedVideoContextKey = null;
        _savedControllers.clear();
        if (failedController is VideoDetailController) {
          _releaseSavedVideoOwner(
            controller: failedController,
            player: failedPlayer,
            disposePlayer: failedFromPop,
            immediate: true,
          );
        }
        _scheduleDisposeRetiredControllers(failedController, failedAdditional);
      }
    });
  }

  static T? getSavedController<T>() =>
      _savedController is T ? _savedController as T : null;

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
    _isFromPop = false;
    // 瞬时关闭(X 关闭已在窗体侧播完淡出、被其他视频抢占、握手 finalize 等)
    // 一律复位相位机;若页面此后才上报 attach,协调器会立即回调防止其
    // 停留在透明占位
    transition.reset();
    // isNativePip 是 响应式状态 变量，不能在 build 阶段（如 initState）同步修改，
    // 否则会触发 订阅组件 rebuild 导致 "setState during build" 错误。
    // 延迟到当前帧结束后再更新。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      isNativePip = false;
    });

    final closeCallback = callOnClose ? _onCloseCallback : null;
    final playerController = _savedPlayerController;
    // 静态引用即将被清空，释放 owner 所需的引用必须在此捕获
    final ownerToRelease = releaseSavedOwner ? _savedController : null;
    if (ownerToRelease is VideoDetailController) {
      // 在新页面初始化共享播放器之前同步采集当前位置并落盘离线进度/上报心跳
      _snapshotSavedVideoProgress(
        controller: ownerToRelease,
        player: playerController,
      );
    }
    _onCloseCallback = null;
    _onTapToReturnCallback = null;

    // 清理控制器缓存，防止内存泄漏和状态污染
    if (kDebugMode &&
        (_savedController != null || _savedControllers.isNotEmpty)) {
      debugPrint(
        '[PiP] Clearing cached controllers, resetState: $shouldResetState, targetContextKey: $targetContextKey, savedContextKey: $_savedVideoContextKey',
      );
    }

    // 同步停止定时器与监听，并捕获待退休控制器引用；完整资源释放（可能触碰 响应式状态）
    // 延后到 overlay 移除且脱离 build 阶段后执行，且仅针对已由 GetX 关闭（离栈）的实例。
    final retiredController = shouldResetState ? _savedController : null;
    final retiredAdditional = shouldResetState
        ? _savedControllers.values.toList(growable: false)
        : const <dynamic>[];
    if (shouldResetState) {
      _resetAndStopControllerTimers(retiredController, retiredAdditional);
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
        if (overlayToRemove != null && overlayToRemove.mounted) {
          overlayToRemove.remove();
          if (kDebugMode) {
            debugPrint('[PiP] Overlay entry removed successfully');
          }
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
          immediate: immediate,
          progressAlreadySaved: true,
        );
      }
      closeCallback?.call();
      if (shouldResetState &&
          (retiredController != null || retiredAdditional.isNotEmpty)) {
        _scheduleDisposeRetiredControllers(
          retiredController,
          retiredAdditional,
        );
      }
    }

    if (immediate) {
      removeAndCallback();
    } else {
      Future.delayed(const Duration(milliseconds: 300), removeAndCallback);
    }
  }
}
