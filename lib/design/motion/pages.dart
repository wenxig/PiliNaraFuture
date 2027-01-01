import 'package:animations/animations.dart'
    show SharedAxisPageTransitionsBuilder, SharedAxisTransitionType;
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder, CupertinoPageTransition;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/domain/page_motion.dart';

/// The native builder remains Flutter's own builder, including Android's
/// predictive-back progress and Cupertino's interactive back gesture.
PageTransitionsTheme pageTransitions({
  required PageMotion style,
  required bool predictiveBack,
  required bool swipeBack,
}) {
  if (style != PageMotion.native) {
    final builder = _PageStyle(style, swipeBack);
    return PageTransitionsTheme(
      builders: {
        for (final platform in TargetPlatform.values) platform: builder,
      },
    );
  }
  return PageTransitionsTheme(
    builders: {
      ...const PageTransitionsTheme().builders,
      TargetPlatform.android: predictiveBack
          ? const PredictiveBackPageTransitionsBuilder()
          : const ZoomPageTransitionsBuilder(),
      if (!swipeBack) ...{
        TargetPlatform.iOS: const ZoomPageTransitionsBuilder(),
        TargetPlatform.macOS: const ZoomPageTransitionsBuilder(),
      },
    },
  );
}

PageMotion pageMotionOf(BuildContext context) {
  final theme = Theme.of(context);
  final builder = theme.pageTransitionsTheme.builders[theme.platform];
  return builder is _PageStyle ? builder.style : PageMotion.native;
}

bool pageMotionEnabled(BuildContext context) =>
    !MediaQuery.disableAnimationsOf(context) &&
    pageMotionOf(context) != PageMotion.noTransition;

class _PageStyle extends PageTransitionsBuilder {
  const _PageStyle(this.style, this.swipeBack);
  final PageMotion style;
  final bool swipeBack;

  PageTransitionsBuilder? get _standard => switch (style) {
    .fade => const FadeUpwardsPageTransitionsBuilder(),
    .zoom || .topLevel => const ZoomPageTransitionsBuilder(),
    .cupertino ||
    .cupertinoDialog when swipeBack => const CupertinoPageTransitionsBuilder(),
    .sharedAxis => const SharedAxisPageTransitionsBuilder(
      transitionType: SharedAxisTransitionType.horizontal,
    ),
    _ => null,
  };

  @override
  Duration get transitionDuration => style == PageMotion.noTransition
      ? Duration.zero
      : _standard?.transitionDuration ?? super.transitionDuration;

  @override
  Duration get reverseTransitionDuration =>
      _standard?.reverseTransitionDuration ?? transitionDuration;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      _standard?.delegatedTransition;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (style == PageMotion.noTransition ||
        MediaQuery.disableAnimationsOf(context)) {
      return child;
    }
    if (_standard case final builder?) {
      return builder.buildTransitions(
        route,
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    final progress = animation.drive(CurveTween(curve: AppMotion.out));
    Widget slide(Offset from, {bool fade = false}) {
      final page = fade
          ? FadeTransition(opacity: progress, child: child)
          : child;
      return SlideTransition(
        position: progress.drive(Tween(begin: from, end: Offset.zero)),
        child: page,
      );
    }

    return switch (style) {
      .leftToRight => slide(const Offset(-1, 0)),
      .rightToLeft => slide(const Offset(1, 0)),
      .upToDown => slide(const Offset(0, -1)),
      .downToUp => slide(const Offset(0, 1)),
      .leftToRightWithFade => slide(const Offset(-1, 0), fade: true),
      .rightToLeftWithFade => slide(const Offset(1, 0), fade: true),
      .fadeIn => FadeTransition(opacity: progress, child: child),
      .cupertino || .cupertinoDialog => CupertinoPageTransition(
        primaryRouteAnimation: animation,
        secondaryRouteAnimation: secondaryAnimation,
        linearTransition: route.popGestureInProgress,
        child: child,
      ),
      .size => Align(
        child: SizeTransition(sizeFactor: progress, child: child),
      ),
      .circularReveal => ClipPath(clipper: _Reveal(progress), child: child),
      _ => child,
    };
  }
}

class _Reveal extends CustomClipper<Path> {
  const _Reveal(this.progress) : super(reclip: progress);
  final Animation<double> progress;

  @override
  Path getClip(Size size) {
    final center = size.center(Offset.zero);
    return Path()..addOval(
      Rect.fromCircle(center: center, radius: center.distance * progress.value),
    );
  }

  @override
  bool shouldReclip(_Reveal oldClipper) => oldClipper.progress != progress;
}

/// Both addressable pages and transient editors use the same material theme.
class MotionPageRoute<T> extends MaterialPageRoute<T> {
  MotionPageRoute({
    required super.builder,
    super.settings,
    super.allowSnapshotting,
    super.fullscreenDialog,
  });

  @override
  Duration get transitionDuration =>
      AppMotion.reduced ? Duration.zero : super.transitionDuration;
  @override
  Duration get reverseTransitionDuration =>
      AppMotion.reduced ? Duration.zero : super.reverseTransitionDuration;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => MediaQuery.disableAnimationsOf(context)
      ? child
      : super.buildTransitions(context, animation, secondaryAnimation, child);
}

/// Short-lived views with typed results and no restorable address.
Future<T?> openPage<T>(
  BuildContext context,
  WidgetBuilder builder, {
  String? name,
}) => Navigator.of(context).push<T>(
  MotionPageRoute<T>(
    builder: builder,
    settings: name == null ? null : RouteSettings(name: name),
  ),
);
