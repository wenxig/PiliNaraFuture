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
    this.label,
  });
  final double value, min, max;
  final EdgeInsetsGeometry? padding;
  final int? divisions;
  final ValueChanged<double>? onPreview;
  final ValueChanged<double> onCommit;
  final String? label;
  @override
  State<SettingsSlider> createState() => _SettingsSliderState();
}

class _SettingsSliderState extends State<SettingsSlider> {
  Timer? _previewTimer, _commitTimer;
  double? _draft, _start, _preview;
  bool _touch = false, _cancelled = false;
  void _changed(double v) {
    if (_cancelled) return;
    _start ??= widget.value;
    setState(() => _draft = v);
    if (widget.onPreview != null && _previewTimer == null) {
      _previewTimer = Timer(const Duration(milliseconds: 32), () {
        _previewTimer = null;
        if (_draft != null && _preview != _draft)
          widget.onPreview!(_preview = _draft!);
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
    _touch = false;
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

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) {
      _touch = true;
      _cancelled = false;
    },
    onPointerCancel: (_) => _cancel(),
    onPointerUp: (_) {
      scheduleMicrotask(() {
        _touch = false;
        if (mounted && !_cancelled && _draft != null) {
          _commitTimer?.cancel();
          _commit();
        }
      });
    },
    child: Slider(
      padding: widget.padding,
      value: (_draft ?? widget.value).clamp(widget.min, widget.max),
      min: widget.min,
      max: widget.max,
      divisions: widget.divisions,
      label: widget.label ?? (_draft ?? widget.value).toStringAsFixed(2),
      onChangeStart: (_) {
        _cancelled = false;
        _commitTimer?.cancel();
      },
      onChanged: _changed,
      onChangeEnd: (v) {
        if (_touch || _cancelled || _draft == null) return;
        _commitTimer?.cancel();
        _commitTimer = Timer(
          const Duration(milliseconds: 180),
          _commit,
        );
      },
    ),
  );
}
