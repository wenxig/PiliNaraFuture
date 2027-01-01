import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/domain/loading_state.dart';

enum _Stage {
  loading,
  empty,
  content,
  failed;

  static _Stage of(LoadingState<Object?> state) => switch (state) {
    Loading() => loading,
    Failure() => failed,
    Success(response: null) => empty,
    Success(response: Iterable(isEmpty: true)) => empty,
    Success() => content,
  };
}

/// Change the visible phase without keeping an obsolete list, its scroll
/// controller, or a duplicate set of Hero tags alive during the transition.
/// Snapshot the stage now: paginated lists may be mutated in place.
class LoadTransition extends StatefulWidget {
  LoadTransition({
    super.key,
    required LoadingState<Object?> state,
    required this.child,
  }) : _stage = _Stage.of(state),
       _sliver = false;
  LoadTransition.sliver({
    super.key,
    required LoadingState<Object?> state,
    required this.child,
  }) : _stage = _Stage.of(state),
       _sliver = true;

  final Widget child;
  final _Stage _stage;
  final bool _sliver;

  @override
  State<LoadTransition> createState() => _LoadTransitionState();
}

class _LoadTransitionState extends State<LoadTransition>
    with SingleTickerProviderStateMixin {
  AnimationController? _motion;
  bool _enabled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (!_enabled) _motion?.value = 1;
  }

  @override
  void didUpdateWidget(LoadTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled || oldWidget._stage == widget._stage) return;
    final motion = _motion ??= AnimationController(
      vsync: this,
      duration: AppMotion.feedback,
    );
    // A retry can resolve in a single frame. Keep the existing fade in flight.
    if (!motion.isAnimating) motion.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final opacity =
        _motion?.drive(
          Tween(begin: .32, end: 1.0).chain(CurveTween(curve: AppMotion.out)),
        ) ??
        kAlwaysCompleteAnimation;
    if (widget._sliver) {
      return SliverFadeTransition(
        opacity: opacity,
        alwaysIncludeSemantics: true,
        sliver: widget.child,
      );
    }
    return FadeTransition(
      opacity: opacity,
      alwaysIncludeSemantics: true,
      child: widget.child,
    );
  }

  @override
  void dispose() {
    _motion?.dispose();
    super.dispose();
  }
}
