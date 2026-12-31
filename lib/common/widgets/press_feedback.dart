import 'package:flutter/gestures.dart' show kPrimaryButton, kTouchSlop;
import 'package:flutter/physics.dart' show SpringSimulation;
import 'package:material_ui/material_ui.dart';

/// Keep the Material surface, ink and hit area stationary. Only the content moves.
class PressFeedback extends StatefulWidget {
  const PressFeedback({super.key, required this.child, required this.enabled});

  final Widget child;
  final bool enabled;

  static Widget buttonLayer(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) => PressFeedback(
    enabled: !states.contains(WidgetState.disabled),
    child: child!,
  );

  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback>
    with SingleTickerProviderStateMixin {
  static const _press = SpringDescription(
    mass: 1,
    stiffness: 2500,
    damping: 100,
  );
  static const _release = SpringDescription(
    mass: 1,
    stiffness: 1024,
    damping: 64,
  );
  late final _scale = AnimationController(vsync: this, value: 1);
  int? _pointer;
  late Offset _origin;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) _reset();
  }

  @override
  void didUpdateWidget(PressFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && oldWidget.enabled) _reset();
  }

  void _reset() {
    _pointer = null;
    if (_scale.isAnimating || _scale.value != 1) _scale.value = 1;
  }

  void _animate(SpringDescription spring, double target) {
    _scale.animateWith(
      SpringSimulation(
        spring,
        _scale.value,
        target,
        _scale.velocity,
        snapToEnd: true,
      ),
    );
  }

  void _down(PointerDownEvent event) {
    if (_pointer != null || event.buttons != kPrimaryButton) return;
    _pointer = event.pointer;
    _origin = event.position;
    _animate(_press, .96);
  }

  void _end(PointerEvent event) {
    if (_pointer != event.pointer) return;
    _pointer = null;
    _animate(_release, 1);
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && !_reduced;
    // Observe without competing with InkWell or a parent scrollable.
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: active ? _down : null,
      onPointerMove: (event) {
        if (_pointer == event.pointer &&
            (event.position - _origin).distanceSquared >
                kTouchSlop * kTouchSlop) {
          _end(event);
        }
      },
      onPointerUp: _end,
      onPointerCancel: _end,
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }

  @override
  void dispose() {
    _scale.dispose();
    super.dispose();
  }
}
