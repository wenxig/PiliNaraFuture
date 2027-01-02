import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

enum PublishMotion { bottom, adaptive, fade, scale }

class PublishRoute<T> extends PopupRoute<T> {
  PublishRoute({
    required this.pageBuilder,
    this.barrierDismissible = true,
    this.barrierLabel,
    this.barrierColor = const Color(0x80000000),
    Duration? transitionDuration,
    this.motion = PublishMotion.bottom,
    super.settings,
  }) : _duration =
           transitionDuration ??
           (motion == PublishMotion.bottom || motion == PublishMotion.adaptive
               ? AppMotion.layout
               : AppMotion.standard);

  final RoutePageBuilder pageBuilder;

  @override
  final bool barrierDismissible;

  @override
  final String? barrierLabel;

  @override
  final Color barrierColor;

  final PublishMotion motion;
  final Duration _duration;
  late final _progress = _PanelProgress(
    motion == PublishMotion.bottom || motion == PublishMotion.adaptive
        ? AppMotion.drawer
        : AppMotion.out,
  );

  @override
  Duration get transitionDuration =>
      AppMotion.reduced ? AppMotion.instant : _duration;

  @override
  Duration get reverseTransitionDuration =>
      AppMotion.reduced ? AppMotion.instant : AppMotion.standard;

  @override
  bool didPop(T? result) {
    if (!willHandlePopInternally) {
      final current = animation!.value;
      _progress.exitStart = current;
      // reverse() already scales its duration by the raw controller value.
      if (current > 0) {
        controller!.reverseDuration =
            reverseTransitionDuration *
            (_progress.enter.transform(current) / current);
      }
    }
    return super.didPop(result);
  }

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      motion == PublishMotion.adaptive ? _background : null;

  Widget? _background(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondary,
    bool allowSnapshotting,
    Widget? child,
  ) {
    if (MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.orientationOf(context) != Orientation.landscape) {
      return child;
    }
    return ScaleTransition(
      scale: secondary.drive(_progress).drive(Tween(begin: 1.0, end: .985)),
      child: child,
    );
  }

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: pageBuilder(context, animation, secondaryAnimation),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) {
      return FadeTransition(opacity: animation, child: child);
    }
    final progress = animation.drive(_progress);
    if (motion == PublishMotion.fade || motion == PublishMotion.scale) {
      final fade = FadeTransition(opacity: progress, child: child);
      return motion == PublishMotion.fade
          ? fade
          : ScaleTransition(
              scale: progress.drive(Tween(begin: .94, end: 1.0)),
              child: fade,
            );
    }
    final side =
        motion == PublishMotion.adaptive &&
        MediaQuery.orientationOf(context) == Orientation.landscape;
    return SlideTransition(
      position: progress.drive(
        Tween(
          begin: side ? const Offset(1, 0) : const Offset(0, 1),
          end: Offset.zero,
        ),
      ),
      child: child,
    );
  }
}

// A reversal starts at the displayed position, even during the first frame.
class _PanelProgress extends Animatable<double> {
  _PanelProgress(this.enter);
  final Curve enter;
  double? exitStart;

  @override
  double transform(double t) {
    final start = exitStart;
    if (start == null || start == 0 || t >= start) return enter.transform(t);
    return enter.transform(start) *
        (1 - AppMotion.out.transform(1 - t / start));
  }
}
