import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/design/motion/handle_drag.dart';

/// Edge-only dismissal for panels that also contain a scrollable or a pager.
/// Keep layout stationary. A cancelled pointer always rebounds, including
/// platforms where the drag recognizer reports a normal end after cancel.
class EdgeDismiss extends StatefulWidget {
  const EdgeDismiss({
    super.key,
    required this.width,
    required this.onDismiss,
    required this.child,
    this.touchSlop,
  });
  static const edge = 30.0;
  final double width;
  final double? touchSlop;
  final bool Function() onDismiss;
  final Widget child;

  @override
  State<EdgeDismiss> createState() => _EdgeDismissState();
}

class _EdgeDismissState extends State<EdgeDismiss>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 576,
    damping: 48,
  );
  late final _distance = AnimationController.unbounded(vsync: this);
  double _direction = 1;
  bool _reduced = false;
  double _travel = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) _distance.value = 0;
  }

  @override
  void dispose() {
    _distance.dispose();
    super.dispose();
  }

  bool _accept(Offset position) {
    if (widget.width <= 0) return false;
    final x = position.dx;
    if (x > EdgeDismiss.edge && x < widget.width - EdgeDismiss.edge) {
      return false;
    }
    _direction = x < widget.width / 2 ? 1 : -1;
    return true;
  }

  void _start() {
    _distance.stop();
    _travel = (_direction * _distance.value).clamp(0, widget.width);
  }

  void _update(double distance) {
    _travel = (_travel + _direction * distance).clamp(0, widget.width);
    if (!_reduced) _distance.value = _travel * _direction;
  }

  void _rebound(double velocity) {
    if (_reduced || _distance.value == 0) return;
    _distance.animateWith(
      SpringSimulation(_spring, _distance.value, 0, velocity, snapToEnd: true),
    );
  }

  void _end(double velocity) {
    final inward = velocity * _direction;
    final commit =
        inward > -480 && (_travel >= 100 || (_travel >= 28 && inward >= 750));
    if (commit && widget.onDismiss()) return;
    _rebound(velocity.clamp(-1200, 1200));
  }

  @override
  Widget build(BuildContext context) => HandleDrag(
    axis: Axis.horizontal,
    touchSlop: widget.touchSlop,
    accept: _accept,
    onStart: _start,
    onUpdate: _update,
    onEnd: _end,
    onCancel: () => _rebound(0),
    child: AnimatedBuilder(
      animation: _distance,
      child: widget.child,
      builder: (context, child) {
        final dx = _distance.value;
        final progress = (dx.abs() / 160).clamp(0.0, 1.0);
        return Transform.translate(
          offset: Offset(dx * .3, 0),
          child: Transform.scale(scale: 1 - .035 * progress, child: child),
        );
      },
    ),
  );
}
