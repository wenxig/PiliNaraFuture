import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Let scrollables compete normally, but only admit a drag starting on the
/// handle. Pointer cancellation and a second contact must never commit a drag.
class HandleDrag extends StatefulWidget {
  const HandleDrag({
    super.key,
    required this.axis,
    required this.accept,
    required this.onStart,
    required this.onUpdate,
    required this.onEnd,
    required this.onCancel,
    required this.child,
    this.touchSlop,
    this.trackpad = false,
  });
  final Axis axis;
  final bool Function(Offset position) accept;
  final VoidCallback onStart;
  final ValueChanged<double> onUpdate;
  final ValueChanged<double> onEnd;
  final VoidCallback onCancel;
  final double? touchSlop;
  final bool trackpad;
  final Widget child;

  @override
  State<HandleDrag> createState() => _HandleDragState();
}

class _HandleDragState extends State<HandleDrag> {
  DragGestureRecognizer? _recognizer;
  int? _pointer;
  bool _dragging = false;

  DragGestureRecognizer _create() =>
      (widget.axis == Axis.horizontal
            ? HorizontalDragGestureRecognizer(debugOwner: this)
            : VerticalDragGestureRecognizer(debugOwner: this))
        ..dragStartBehavior = DragStartBehavior.down
        ..onStart = (_) {
          if (_pointer == null) return;
          _dragging = true;
          widget.onStart();
        }
        ..onUpdate = (details) {
          if (_dragging) widget.onUpdate(details.primaryDelta!);
        }
        ..onEnd = (details) {
          if (!_dragging) return;
          _pointer = null;
          _dragging = false;
          widget.onEnd(details.primaryVelocity ?? 0);
        }
        ..onCancel = _cancel;

  @override
  void didUpdateWidget(HandleDrag oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.axis != oldWidget.axis) {
      _cancel();
      _recognizer?.dispose();
      _recognizer = null;
    }
  }

  void _down(PointerEvent event) {
    if (_pointer != null) {
      _cancel();
      return;
    }
    if (event is PointerDownEvent && event.buttons != kPrimaryButton ||
        !widget.accept(event.localPosition)) {
      return;
    }
    _pointer = event.pointer;
    final recognizer = (_recognizer ??= _create())
      ..gestureSettings = widget.touchSlop == null
          ? MediaQuery.gestureSettingsOf(context)
          : DeviceGestureSettings(touchSlop: widget.touchSlop);
    if (event is PointerPanZoomStartEvent) {
      recognizer.addPointerPanZoom(event);
    } else if (event is PointerDownEvent) {
      recognizer.addPointer(event);
    }
  }

  void _cancel() {
    _pointer = null;
    if (!_dragging) return;
    _dragging = false;
    widget.onCancel();
  }

  @override
  void dispose() {
    _pointer = null;
    _dragging = false;
    _recognizer?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: _down,
    onPointerPanZoomStart: widget.trackpad ? _down : null,
    onPointerCancel: (event) {
      if (event.pointer == _pointer) _cancel();
    },
    child: widget.child,
  );
}
