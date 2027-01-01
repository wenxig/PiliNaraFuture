import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/window.dart';
import 'package:pilinarafuture/features/player/presentation/window_transition.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/mini_player.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/services/route_stack_observer.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

final class _Attachment {
  _Attachment(this.source, this.player, this.restore)
    : detach = source.retain();
  final MiniPlayerSource source;
  final PlPlayerController player;
  final VoidCallback restore;
  final VoidCallback detach;
  OverlayEntry? entry;
}

abstract final class PipOverlayService {
  static _Attachment? _active;
  static MiniPlayerSource? get owner => _active?.source;
  static bool get isInPipMode => _active != null;
  static bool isCurrentOwner(MiniPlayerSource source) =>
      identical(owner, source);
  static final _isNativePip = signal(false);
  static bool get isNativePip => _isNativePip.value;
  static set isNativePip(bool value) => _isNativePip.value = value;
  static final transition = PipTransitionCoordinator()
    ..onRestoreFinished = () => stopPip(MiniPlayerExit.restored);

  static void onTapToReturn() {
    final current = _active;
    if (current != null &&
        transition.phase != PipPhase.restoring &&
        transition.beginRestore()) {
      current.restore();
    }
  }

  /// Pull the full page back only for the current video. A late navigation
  /// event from a former overlay cannot restore an unrelated playback.
  static MiniPlayerSource? matchingSource(Map args) {
    final source = owner;
    final id = videoFromArgs(args);
    return id != null && source?.videoIdentity == id ? source : null;
  }

  static void startPip({
    required BuildContext context,
    required PlPlayerController plPlayerController,
    required MiniPlayerSource controller,
    required Widget Function(bool isNative, double width, double height)
    videoPlayerBuilder,
    required VoidCallback onTapToReturn,
    Rect? sourceRect,
  }) {
    if (_active != null) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    final current = _active = _Attachment(
      controller,
      plPlayerController,
      onTapToReturn,
    );
    controller.enterMiniPlayer();
    transition.beginEnter(sourceRect: sourceRect);

    bool active() => identical(_active, current);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!active()) return;
      if (overlay == null || !overlay.mounted) {
        stopPip();
        return;
      }
      final entry = OverlayEntry(
        builder: (_) => PipWindow(
          transition: transition,
          isVertical: controller.verticalSource,
          nativePip: _isNativePip,
          player: () => active() ? plPlayerController : null,
          videoPlayerBuilder: videoPlayerBuilder,
          onDispose: () {
            if (active()) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (active()) stopPip();
              });
            }
          },
          onClose: () {
            if (active()) stopPip();
          },
          onTapToReturn: () {
            if (active()) PipOverlayService.onTapToReturn();
          },
        ),
      );
      try {
        overlay.insert(entry);
        current.entry = entry;
      } catch (_) {
        entry.dispose();
        stopPip();
        rethrow;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (active()) _setSystemAutoPipEnabled(plPlayerController, true);
      });
    });
  }

  /// The window already animates its exit. Detach when the actual overlay
  /// unmounts, even when another session takes its place in the same frame.
  static void stopPip([MiniPlayerExit exit = MiniPlayerExit.closed]) {
    final current = _active;
    if (current == null) return;
    _active = null;
    transition.reset();
    try {
      current.source.leaveMiniPlayer(exit);
      _setSystemAutoPipEnabled(
        current.player,
        routeStackObserver.currentPage.isPlayback,
      );
    } finally {
      final entry = current.entry;
      if (entry == null) {
        current.detach();
      } else {
        if (entry.mounted) {
          entry.addListener(() {
            if (!entry.mounted) current.detach();
          });
        } else {
          current.detach();
        }
        entry
          ..remove()
          ..dispose();
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_active == null) isNativePip = false;
      });
    }
  }

  /// 静默移除 [context] 所在路由正下方连续的视频/直播播放页，返回移除数量。
  /// 手动进小窗前调用：这些页面若留在栈内，当前页 pop 后会作为新顶层收到
  /// didPopNext，发现小窗里不是自己的内容而把小窗关掉。removeRoute 只发
  /// didRemove，RouteObserver 不会据此触发 didPopNext；被移除的页面按普通
  /// 离栈语义 dispose（下一帧），最终由小窗独占播放器。
  /// 只允许明确声明为播放页的路由，保留作者投稿等其他页面。
  static int removeNestedVideoLikeRoutesBelow(BuildContext context) {
    final navigator = nav.navigatorKey.currentState;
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

  static void _setSystemAutoPipEnabled(
    PlPlayerController plPlayerController,
    bool enabled,
  ) {
    // 1. 基础条件判断
    if (!PlatformUtils.isAndroid ||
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
}
