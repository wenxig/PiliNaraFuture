import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/handle_drag.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';

/// A resize handle whose logical value can increase in either direction.
/// Dragging keeps sub-pixel deltas even before the next build. Keyboard and
/// screen reader changes are discrete. A cancelled gesture restores its draft.
class HorizontalAdjustment extends StatefulWidget {
  const HorizontalAdjustment({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.child,
    this.step = 1,
    this.unitsPerPixel = 1,
    this.onStart,
    this.onCancel,
    this.onCommit,
    this.onReset,
    this.format,
  }) : assert(step > 0),
       assert(min <= max),
       assert(unitsPerPixel != 0);

  final String label;
  final double value, min, max, step, unitsPerPixel;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onCommit;
  final VoidCallback? onStart, onCancel, onReset;
  final String Function(double)? format;
  final Widget child;

  @override
  State<HorizontalAdjustment> createState() => _HorizontalAdjustmentState();
}

class _HorizontalAdjustmentState extends State<HorizontalAdjustment> {
  double? _initial, _draft;
  bool _focus = false;
  double _bound(double value) => value.clamp(widget.min, widget.max);
  String _format(double value) =>
      widget.format?.call(value) ?? value.round().toString();

  void _start() {
    _initial = _draft = widget.value;
    widget.onStart?.call();
  }

  void _move(double delta) {
    final current = _draft;
    if (current == null || !delta.isFinite) return;
    final next = _bound(current + delta * widget.unitsPerPixel);
    if (next == current) return;
    _draft = next;
    widget.onChanged(next);
  }

  void _end(double _) {
    final next = _draft, initial = _initial;
    _initial = _draft = null;
    if (next != null && initial != next) widget.onCommit?.call(next);
  }

  void _cancel() {
    final initial = _initial;
    _initial = _draft = null;
    if (initial == null) return;
    if (widget.onCancel case final cancel?) {
      cancel();
    } else {
      widget.onChanged(_bound(initial));
    }
  }

  void _step(double direction) {
    if (_draft != null) return;
    final next = _bound(widget.value + direction * widget.step);
    if (next == widget.value) return;
    widget.onChanged(next);
    widget.onCommit?.call(next);
  }

  @override
  Widget build(BuildContext context) {
    final up = _bound(widget.value + widget.step);
    final down = _bound(widget.value - widget.step);
    final sign = widget.unitsPerPixel.sign;
    return Semantics(
      slider: true,
      label: widget.label,
      value: _format(widget.value),
      increasedValue: up > widget.value ? _format(up) : null,
      decreasedValue: down < widget.value ? _format(down) : null,
      onIncrease: up > widget.value ? () => _step(1) : null,
      onDecrease: down < widget.value ? () => _step(-1) : null,
      onTap: widget.onReset,
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
              _step(sign),
          const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
              _step(-sign),
          const SingleActivator(LogicalKeyboardKey.arrowUp): () => _step(1),
          const SingleActivator(LogicalKeyboardKey.arrowDown): () => _step(-1),
          const SingleActivator(LogicalKeyboardKey.enter): ?widget.onReset,
        },
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.resizeLeftRight,
          onShowFocusHighlight: (visible) => setState(() => _focus = visible),
          child: HandleDrag(
            axis: Axis.horizontal,
            accept: (_) => true,
            onStart: _start,
            onUpdate: _move,
            onEnd: _end,
            onCancel: _cancel,
            child: GestureDetector(
              excludeFromSemantics: true,
              behavior: HitTestBehavior.opaque,
              onDoubleTap: widget.onReset,
              child: AnimatedContainer(
                duration: AppMotion.duration(context, AppMotion.feedback),
                foregroundDecoration: BoxDecoration(
                  border: Border.all(
                    width: 2,
                    color: _focus
                        ? ColorScheme.of(context).primary
                        : Colors.transparent,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ExcludeSemantics(child: widget.child),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
