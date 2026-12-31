import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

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
  late final _recognizer = HorizontalDragGestureRecognizer(debugOwner: this)
    ..dragStartBehavior = DragStartBehavior.down
    ..onStart = _start
    ..onUpdate = _update
    ..onEnd = _end
    ..onCancel = _cancel;
  bool _tracking = false;
  bool _dragging = false;
  int? _pointer;
  double _direction = 1;
  bool _reduced = false;
  double _travel = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) _distance.value = 0;
    _recognizer.gestureSettings = widget.touchSlop == null
        ? MediaQuery.gestureSettingsOf(context)
        : DeviceGestureSettings(touchSlop: widget.touchSlop);
  }

  @override
  void dispose() {
    _tracking = false;
    _recognizer.dispose();
    _distance.dispose();
    super.dispose();
  }

  void _down(PointerDownEvent event) {
    if (_tracking) {
      _cancel();
      return;
    }
    if (event.buttons != kPrimaryButton || widget.width <= 0) return;
    final x = event.localPosition.dx;
    if (x > EdgeDismiss.edge && x < widget.width - EdgeDismiss.edge) return;
    _direction = x < widget.width / 2 ? 1 : -1;
    _pointer = event.pointer;
    _tracking = true;
    _recognizer.addPointer(event);
  }

  void _start(DragStartDetails details) {
    if (!_tracking) return;
    _dragging = true;
    _distance.stop();
    _travel = (_direction * _distance.value).clamp(0, widget.width);
  }

  void _update(DragUpdateDetails details) {
    if (!_dragging || !_tracking) return;
    _travel = (_travel + _direction * details.delta.dx).clamp(0, widget.width);
    if (!_reduced) _distance.value = _travel * _direction;
  }

  void _rebound(double velocity) {
    if (_reduced || _distance.value == 0) return;
    _distance.animateWith(
      SpringSimulation(_spring, _distance.value, 0, velocity, snapToEnd: true),
    );
  }

  void _cancel() {
    if (!_tracking) return;
    _tracking = false;
    _pointer = null;
    if (_dragging) _rebound(0);
    _dragging = false;
  }

  void _end(DragEndDetails details) {
    if (!_tracking || !_dragging) return;
    _tracking = _dragging = false;
    _pointer = null;
    final velocity = details.velocity.pixelsPerSecond.dx;
    final inward = velocity * _direction;
    final commit =
        inward > -480 && (_travel >= 100 || (_travel >= 28 && inward >= 750));
    if (commit && widget.onDismiss()) return;
    _rebound(velocity.clamp(-1200, 1200));
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _down,
    onPointerCancel: (event) {
      if (_pointer == event.pointer) _cancel();
    },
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
