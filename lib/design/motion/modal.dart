import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

/// Preserve the framework's themes, focus trap, barrier, external windows and
/// typed result. Only the dialog content scales, never the scrim.
Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final motion = _DialogMotion(context);
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    animationStyle: motion.style,
    builder: motion.wrap(builder),
  );
}

/// Some surfaces need their actual Route to await disposal or close it on
/// orientation changes. Use the same presentation as ordinary dialogs.
DialogRoute<T> appDialogRoute<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool? requestFocus,
  Color barrierColor = Colors.black54,
  bool useSafeArea = true,
  CapturedThemes? themes,
}) {
  final motion = _DialogMotion(context);
  return DialogRoute<T>(
    context: context,
    themes: themes,
    requestFocus: requestFocus,
    barrierColor: barrierColor,
    useSafeArea: useSafeArea,
    animationStyle: motion.style,
    builder: motion.wrap(builder),
  );
}

final class _DialogMotion {
  _DialogMotion(BuildContext context)
    : origin = MediaQuery.disableAnimationsOf(context)
          ? null
          : _origin(context);

  final Alignment? origin;

  AnimationStyle get style => origin == null
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          curve: AppMotion.out,
          reverseCurve: AppMotion.out,
          duration: AppMotion.standard,
        );

  WidgetBuilder wrap(WidgetBuilder builder) => (dialog) {
    final route = ModalRoute.of(dialog);
    final animation = route is DialogRoute ? route.animation : null;
    final alignment = origin;
    if (animation == null || alignment == null) return builder(dialog);
    return ScaleTransition(
      alignment: alignment,
      scale: MediaQuery.disableAnimationsOf(dialog)
          ? kAlwaysCompleteAnimation
          : animation.drive(
              Tween(
                begin: .96,
                end: 1.0,
              ).chain(CurveTween(curve: AppMotion.out)),
            ),
      child: Builder(builder: builder),
    );
  };
}

/// A page-sized context or a detached sliver has no meaningful origin.
/// Read geometry once, never during the animation or after an async gap.
Alignment _origin(BuildContext context) {
  final size = MediaQuery.sizeOf(context);
  if (size.isEmpty) return Alignment.center;
  final box = context.findRenderObject();
  if (box is! RenderBox ||
      !box.attached ||
      !box.hasSize ||
      box.size.isEmpty ||
      (box.size.width >= size.width * .9 &&
          box.size.height >= size.height * .8)) {
    return Alignment.center;
  }
  final center = box.localToGlobal(box.size.center(Offset.zero));
  if (!(Offset.zero & size).contains(center)) return Alignment.center;
  return Alignment(
    2 * center.dx / size.width - 1,
    2 * center.dy / size.height - 1,
  );
}

/// Keep Material's drag recognizer and velocity handoff. The original options
/// distinguish compact lists, editors, and panels with their own drag surface.
Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = false,
  bool useRootNavigator = false,
  bool enableDrag = true,
  bool? showDragHandle,
  BoxConstraints? constraints,
  Color? backgroundColor,
  ShapeBorder? shape,
  Clip? clipBehavior,
}) => showModalBottomSheet<T>(
  context: context,
  builder: builder,
  isScrollControlled: isScrollControlled,
  useSafeArea: useSafeArea,
  useRootNavigator: useRootNavigator,
  enableDrag: enableDrag,
  showDragHandle: showDragHandle,
  constraints: constraints,
  backgroundColor: backgroundColor,
  shape: shape,
  clipBehavior: clipBehavior,
  sheetAnimationStyle: MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : const AnimationStyle(
          duration: AppMotion.layout,
          reverseDuration: AppMotion.standard,
          curve: AppMotion.drawer,
          reverseCurve: AppMotion.drawer,
        ),
);
