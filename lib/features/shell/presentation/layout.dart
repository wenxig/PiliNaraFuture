import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart';
import 'package:pilinarafuture/settings/display.dart';
import 'package:pilinarafuture/settings/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/extension/size_ext.dart';

/// The same policy runs for the root and all of its descendants. It receives
/// the current viewport, including desktop window and density changes.
final class ShellLayout {
  const ShellLayout({
    required this.sideOnly,
    required this.bottomOnly,
    required this.adaptive,
    required this.threshold,
    required this.floating,
    required this.materialYou,
    required this.style,
  });
  factory ShellLayout.read() => ShellLayout(
    sideOnly: prefs.read(K.useSideBar),
    bottomOnly: prefs.read(K.alwaysBottomNav),
    adaptive: prefs.read(K.autoSideBar),
    threshold: prefs.sideBarThreshold,
    floating: prefs.read(K.floatingNavBar),
    materialYou: prefs.read(K.enableMYBar),
    style: prefs.floatingNavBarStyle,
  );
  final bool sideOnly;
  final bool bottomOnly;
  final bool adaptive;
  final double threshold;
  final bool floating;
  final bool materialYou;
  final FloatingNavBarStyle style;

  bool bottomAt(Size size) =>
      !sideOnly &&
      (bottomOnly || (adaptive ? size.width < threshold : size.isPortrait));
}
