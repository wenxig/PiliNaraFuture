import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/handle_drag.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';

/// Slide the already laid out panel. A drag takes over exactly at the rendered
/// position, even when it interrupts the initial spring or a previous rebound.
class MotionPanel extends StatefulWidget {
  const MotionPanel({
    super.key,
    required this.onClose,
    required this.onDismissed,
    required this.builder,
    this.dragHeight,
    this.constraints,
  });

  final VoidCallback onClose;
  final VoidCallback onDismissed;
  final WidgetBuilder builder;
  final double? dragHeight;
  final BoxConstraints? constraints;

  @override
  State<MotionPanel> createState() => MotionPanelState();
}

class MotionPanelState extends State<MotionPanel>
    with SingleTickerProviderStateMixin {
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 676,
    damping: 52,
  );
  late final _position = AnimationController(
    vsync: this,
    value: 1,
    duration: AppMotion.standard,
  );
  bool _started = false;
  bool _closing = false;
  bool _reduced = false;
  double _travel = 0;
  double _extent = 1;
  double _exitSpeed = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced = MediaQuery.disableAnimationsOf(context);
    if (_reduced) {
      _position.value = _closing ? 1 : 0;
      if (_closing) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) widget.onDismissed();
        });
      }
    } else if (!_started) {
      _settle(0);
    }
    _started = true;
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  /// A delayed action can finish while this panel is already reversing.
  /// Only the entry of this surface may be removed, never the outer page.
  bool requestClose() {
    if (_closing) return false;
    widget.onClose();
    return _closing;
  }

  void dismiss() {
    if (_closing) return;
    _closing = true;
    if (_reduced) {
      widget.onDismissed();
      return;
    }
    _settle(_exitSpeed);
  }

  Future<void> _settle(double speed) async {
    if (_reduced) return;
    final target = _closing ? 1.0 : 0.0;
    try {
      if (widget.dragHeight == null) {
        await _position.animateTo(target, curve: Curves.easeOut).orCancel;
      } else {
        await _position
            .animateWith(
              SpringSimulation(
                _spring,
                _position.value,
                target,
                speed.clamp(-10, 10),
                snapToEnd: true,
              ),
            )
            .orCancel;
      }
    } on TickerCanceled {
      return;
    }
    if (mounted && _closing && target == 1) widget.onDismissed();
  }

  void _start() {
    if (_closing) return;
    _position.stop();
    _extent = context.size!.height.clamp(1, double.infinity);
    _travel = _position.value;
  }

  void _update(double distance) {
    if (_closing) return;
    _travel = (_travel + distance / _extent).clamp(0, 1);
    if (!_reduced) _position.value = _travel;
  }

  void _end(double velocity) {
    if (_closing) return;
    if (velocity > -480 && (_travel >= .5 || velocity >= 700)) {
      _exitSpeed = velocity / _extent;
      requestClose();
    } else {
      _settle(velocity / _extent);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final constraints =
        widget.constraints ??
        theme.bottomSheetTheme.constraints ??
        (theme.useMaterial3
            ? BottomSheetDefaultsM3(context).constraints
            : null);
    Widget content = Builder(builder: widget.builder);
    if (constraints != null && constraints != const BoxConstraints()) {
      content = Align(
        alignment: Alignment.bottomCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: constraints,
          child: content,
        ),
      );
    }
    if (widget.dragHeight case final height?) {
      content = HandleDrag(
        axis: Axis.vertical,
        accept: (offset) => !_closing && offset.dy < height,
        onStart: _start,
        onUpdate: _update,
        onEnd: _end,
        onCancel: () {
          if (!_closing) _settle(0);
        },
        child: content,
      );
    }
    return AnimatedBuilder(
      animation: _position,
      child: content,
      builder: (context, child) => IgnorePointer(
        ignoring: _closing,
        child: widget.dragHeight == null
            ? Opacity(opacity: 1 - _position.value, child: child)
            : FractionalTranslation(
                translation: Offset(0, _position.value),
                child: child,
              ),
      ),
    );
  }
}
