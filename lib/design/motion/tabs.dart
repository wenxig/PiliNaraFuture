import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

/// TabBar drives the selection and TabBarView reads animationDuration
/// separately. Both must see the current system preference on every switch.
final class AppTabController extends TabController {
  AppTabController({
    required super.length,
    required super.vsync,
    super.initialIndex,
    this.reduceMotion,
  }) : super(animationDuration: AppMotion.layout);

  final bool Function()? reduceMotion;

  @override
  Duration get animationDuration => (reduceMotion?.call() ?? AppMotion.reduced)
      ? Duration.zero
      : super.animationDuration;

  @override
  void animateTo(int value, {Duration? duration, Curve curve = Curves.ease}) {
    final active = animationDuration;
    super.animateTo(
      value,
      duration: active == Duration.zero ? active : duration ?? active,
      curve: curve,
    );
  }
}

/// Preserves the inherited DefaultTabController and its selection as the
/// system setting changes. Pass a non-null duration in *both* directions.
class AppTabs extends StatelessWidget {
  const AppTabs({
    super.key,
    required this.length,
    this.initialIndex = 0,
    required this.child,
  });
  final int length;
  final int initialIndex;
  final Widget child;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: length,
    initialIndex: initialIndex,
    animationDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.layout,
    child: child,
  );
}
