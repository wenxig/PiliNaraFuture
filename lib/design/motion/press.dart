import 'dart:math' show max;

import 'package:flutter/gestures.dart' show kPrimaryButton, kTouchSlop;
import 'package:flutter/physics.dart' show SpringSimulation;
import 'package:material_ui/material_ui.dart';

/// Keep the Material surface, ink and hit area stationary. Only the content moves.
class PressFeedback extends StatefulWidget {
  const PressFeedback({
    super.key,
    required this.child,
    required this.enabled,
    this.behavior = HitTestBehavior.opaque,
    this.dimWhenReduced = false,
  });

  final Widget child;
  final bool enabled;
  final HitTestBehavior behavior;
  final bool dimWhenReduced;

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

  // The deepest control sees the event first. Do not bounce the whole card
  // as well when pressing an inner action. No pointer registry to clean up.
  static final _claimed = Expando<bool>();
  AnimationController? _scale;
  int? _pointer;
  late Offset _origin;
  bool _reduced = false;
  bool _visible = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.disableAnimationsOf(context);
    _visible = TickerMode.valuesOf(context).enabled;
    if (!_visible || _reduced != reduced) _reset();
    _reduced = reduced;
  }

  @override
  void didUpdateWidget(PressFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && oldWidget.enabled) _reset();
  }

  void _reset() {
    _pointer = null;
    _scale?.value = 1;
  }

  void _animate(SpringDescription spring, double target) {
    if (_reduced) {
      if (widget.dimWhenReduced) setState(() {});
      return;
    }
    if (_scale == null) {
      // A scrolling list needs no ticker until an individual target is pressed.
      setState(() => _scale = AnimationController(vsync: this, value: 1));
    }
    final scale = _scale!;
    scale.animateWith(
      SpringSimulation(
        spring,
        scale.value,
        target,
        scale.velocity,
        snapToEnd: true,
      ),
    );
  }

  void _down(PointerDownEvent event) {
    if (event.buttons != kPrimaryButton) return;
    final original = event.original ?? event;
    if (_pointer != null) {
      _claimed[original] = true;
      _releasePointer();
      return;
    }
    if (_claimed[original] != null) return;
    _claimed[original] = true;
    _pointer = event.pointer;
    _origin = event.position;
    // Limit edge travel to 2 logical pixels even for a wide target.
    final extent = context.size?.longestSide ?? 0;
    _animate(_press, extent > 0 ? max(.96, 1 - 4 / extent) : .96);
  }

  void _releasePointer() {
    _pointer = null;
    _animate(_release, 1);
  }

  void _end(PointerEvent event) {
    if (_pointer == event.pointer) _releasePointer();
  }

  void _move(PointerMoveEvent event) {
    if (_pointer == event.pointer &&
        (event.position - _origin).distanceSquared > kTouchSlop * kTouchSlop) {
      _releasePointer();
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.enabled && _visible;
    final scale = _scale ?? kAlwaysCompleteAnimation;
    Widget content = AnimatedBuilder(
      animation: scale,
      builder: (context, child) => Transform.scale(
        scale: scale.value,
        transformHitTests: false,
        child: child,
      ),
      child: widget.child,
    );
    if (widget.dimWhenReduced) {
      content = Opacity(
        opacity: _reduced && _pointer != null ? .74 : 1,
        child: content,
      );
    }
    return Listener(
      behavior: active ? widget.behavior : HitTestBehavior.deferToChild,
      onPointerDown: active ? _down : null,
      onPointerMove: active ? _move : null,
      onPointerUp: active ? _end : null,
      onPointerCancel: active ? _end : null,
      child: content,
    );
  }

  @override
  void dispose() {
    // A drag proxy can replace the original row while its hit-test path
    // still receives move, up and cancel events until the pointer ends.
    _pointer = null;
    _scale?.dispose();
    super.dispose();
  }
}
