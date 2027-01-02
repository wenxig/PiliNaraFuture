import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:window_manager/window_manager.dart';

import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/desktop/calc_window_position.dart';

void showMainWindow() {
  if (!PlatformUtils.isDesktop) return;
  final window = WindowManager.instance.getCurrent();
  if (window == null) return;
  final showTitleBar = prefs.read(K.showWindowTitleBar);
  // macOS 隐藏标题栏时改用 contentUnderTitleBar，保持窗口可拖动
  final useContentUnderTitleBar = PlatformUtils.isMacOS && !showTitleBar;
  final (:minSize, :bounds, :shouldMaximize) = calcWindowBounds();
  window
    ..titleBarStyle = useContentUnderTitleBar || showTitleBar
        ? .normal
        : .hidden
    ..isWindowControlButtonsVisible = true
    ..bounds = bounds
    ..isVisibleInTaskbar = true
    ..title = Constants.appName;
  if (!PlatformUtils.isLinux) window.minimumSize = minSize;
  if (useContentUnderTitleBar) window.setContentUnderTitleBar(true);
  // phosh 等 Wayland 手机/平板的面板是 layer-shell，窗口以全屏状态恢复时
  // 会压在状态栏下面（GDK 不感知 exclusive zone）。
  if (Platform.isLinux && window.isFullScreen) window.isFullScreen = false;
  // Windows / macOS 有正常的 workArea，且已有 WindowController 的源头
  // 守卫，这里只给 Linux 上的 phosh 兜底。
  if (prefs.read(K.isWindowMaximized) || (Platform.isLinux && shouldMaximize)) {
    window.maximize();
  }
  void show([_]) => window
    ..show()
    ..focus();
  switch (WidgetsBinding.instance.schedulerPhase) {
    case .idle || .postFrameCallbacks:
      WidgetsBinding.instance.scheduleFrameCallback(show);
    case .transientCallbacks || .midFrameMicrotasks || .persistentCallbacks:
      WidgetsBinding.instance.addPostFrameCallback(show);
  }
}
