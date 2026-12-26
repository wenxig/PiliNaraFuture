import 'package:flutter/widgets.dart' show WidgetsBinding;
import 'package:material_ui/material_ui.dart' show Cubic;

abstract final class AppMotion {
  // Routes and tab controllers run outside a widget build. Recheck on each action.
  static bool get reduced => WidgetsBinding
      .instance
      .platformDispatcher
      .accessibilityFeatures
      .disableAnimations;

  static const out = Cubic(0.23, 1, 0.32, 1);
  static const move = Cubic(0.77, 0, 0.175, 1);
  static const drawer = Cubic(0.32, 0.72, 0, 1);
  static const instant = Duration(milliseconds: 100);
  static const press = Duration(milliseconds: 140);
  static const title = Duration(milliseconds: 150);
  static const feedback = Duration(milliseconds: 160);
  static const standard = Duration(milliseconds: 200);
  static const layout = Duration(milliseconds: 240);
}
