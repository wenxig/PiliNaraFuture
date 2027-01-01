import 'dart:async';

import 'package:material_ui/material_ui.dart';

/// The thumb follows input immediately. Only external preview work is throttled.
class SettingsSlider extends StatefulWidget {
  const SettingsSlider({
    super.key,
    required this.value,
    this.min = 0,
    this.padding,
    required this.max,
    this.divisions,
    this.onPreview,
    required this.onCommit,
    this.formatValue,
    this.layout,
    this.semanticLabel,
  });
  final double value, min, max;
  final EdgeInsetsGeometry? padding;
  final int? divisions;
  final ValueChanged<double>? onPreview;
  final ValueChanged<double> onCommit;
  final String Function(double)? formatValue;
  final String? semanticLabel;

  /// Use the same uncommitted value as the thumb for nearby labels. This
  /// avoids a second state variable and any preference writes while dragging.
  final Widget Function(BuildContext context, double value, Widget control)?
  layout;
  @override
  State<SettingsSlider> createState() => _SettingsSliderState();
}

class _SettingsSliderState extends State<SettingsSlider> {
  Timer? _previewTimer, _commitTimer;
  double? _draft, _start, _preview;
  int? _pointer;
  bool _cancelled = false;
  void _changed(double v) {
    if (_cancelled) return;
    _start ??= widget.value;
    setState(() => _draft = v);
    if (widget.onPreview != null && _previewTimer == null) {
      _previewTimer = Timer(const Duration(milliseconds: 32), () {
        _previewTimer = null;
        if (_draft != null && _preview != _draft) {
          widget.onPreview!(_preview = _draft!);
        }
      });
    }
  }

  void _commit() {
    _previewTimer?.cancel();
    _previewTimer = null;
    final value = _draft;
    final original = _start;
    if (value != null && _preview != value) widget.onPreview?.call(value);
    setState(() {
      _draft = _start = _preview = null;
    });
    if (value != null && value != original) widget.onCommit(value);
  }

  void _cancel() {
    _cancelled = true;
    _pointer = null;
    _commitTimer?.cancel();
    _previewTimer?.cancel();
    _previewTimer = null;
    if (_start != null && _preview != null) widget.onPreview?.call(_start!);
    setState(() {
      _draft = _start = _preview = null;
    });
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    _commitTimer?.cancel();
    super.dispose();
  }

  String _label(double value) {
    if (widget.formatValue case final format?) return format(value);
    final divisions = widget.divisions;
    final integral =
        divisions != null &&
        widget.min % 1 == 0 &&
        (widget.max - widget.min) % divisions == 0;
    return value.toStringAsFixed(integral ? 0 : 2);
  }

  @override
  Widget build(BuildContext context) {
    final current = (_draft ?? widget.value).clamp(widget.min, widget.max);
    Widget control = Listener(
      onPointerDown: (event) {
        if (_pointer != null) return;
        // Finish a keyboard sequence before starting a new pointer gesture.
        if (_commitTimer?.isActive ?? false) {
          _commitTimer!.cancel();
          _commit();
        }
        _pointer = event.pointer;
        _cancelled = false;
      },
      onPointerCancel: (event) {
        if (_pointer == event.pointer) _cancel();
      },
      onPointerUp: (event) {
        if (_pointer != event.pointer) return;
        scheduleMicrotask(() {
          if (_pointer != event.pointer) return;
          _pointer = null;
          if (mounted && !_cancelled && _draft != null) {
            _commitTimer?.cancel();
            _commit();
          }
        });
      },
      child: Slider(
        showValueIndicator: ShowValueIndicator.onDrag,
        padding: widget.padding,
        value: current,
        min: widget.min,
        max: widget.max,
        divisions: widget.divisions,
        label: _label(current),
        semanticFormatterCallback: _label,
        onChangeStart: (_) {
          _cancelled = false;
          _commitTimer?.cancel();
        },
        onChanged: _changed,
        onChangeEnd: (v) {
          if (_pointer != null || _cancelled || _draft == null) return;
          _commitTimer?.cancel();
          _commitTimer = Timer(
            const Duration(milliseconds: 180),
            _commit,
          );
        },
      ),
    );
    if (widget.semanticLabel case final label?) {
      control = Semantics(label: label, child: control);
    }
    return widget.layout?.call(context, current, control) ?? control;
  }
}
