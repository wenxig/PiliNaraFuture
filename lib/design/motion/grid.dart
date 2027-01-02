import 'dart:ui' show lerpDouble;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

/// Animate local edits to a vertical grid. The model commits immediately.
/// Keep the larger order through the motion, so removed cards can exit without
/// overlays, duplicate heroes, or a second scrollable. Page appends and whole
/// result replacements do not animate all visible tiles.
class ReflowGrid<T> extends StatefulWidget {
  const ReflowGrid({
    super.key,
    required this.items,
    required this.gridDelegate,
    required this.itemBuilder,
    this.onEnd,
  });
  final List<T> items;
  final SliverGridDelegate gridDelegate;

  /// Exact width of the slot, including any padding applied by the card.
  final Widget Function(BuildContext, T, double tileWidth) itemBuilder;
  final VoidCallback? onEnd;

  @override
  State<ReflowGrid<T>> createState() => _ReflowGridState<T>();
}

class _Order<T> {
  _Order(List<T> source) : items = List.unmodifiable(source) {
    for (var i = 0; i < items.length; i++) {
      indexes[items[i]] = i;
    }
  }

  final List<T> items;
  final indexes = Map<T, int>.identity();
  bool get unique => indexes.length == items.length;

  bool containsInOrder(_Order<T> other) {
    if (!unique || !other.unique || items.length < other.items.length) {
      return false;
    }
    var last = -1;
    for (final item in other.items) {
      final index = indexes[item];
      if (index == null || index <= last) return false;
      last = index;
    }
    return true;
  }
}

/// Move through consecutive grid slots, including row wraps. Using the
/// delegate's geometry keeps RTL, spacing and interrupted moves consistent.
final class _SlotMotion extends Animatable<Offset> {
  _SlotMotion(this.layout, this.base, this.from, this.to);
  final SliverGridLayout layout;
  final SliverGridGeometry base;
  final double from, to;

  Offset _origin(int index) {
    final g = layout.getGeometryForChildIndex(index);
    return Offset(g.crossAxisOffset, g.scrollOffset);
  }

  @override
  Offset transform(double t) {
    final slot = lerpDouble(from, to, t)!;
    final lower = slot.floor();
    final p = Offset.lerp(_origin(lower), _origin(slot.ceil()), slot - lower)!;
    return Offset(
      base.crossAxisExtent == 0
          ? 0
          : (p.dx - base.crossAxisOffset) / base.crossAxisExtent,
      base.mainAxisExtent == 0
          ? 0
          : (p.dy - base.scrollOffset) / base.mainAxisExtent,
    );
  }
}

typedef _Pose = ({double slot, double opacity});

class _ReflowGridState<T> extends State<ReflowGrid<T>>
    with SingleTickerProviderStateMixin {
  late _Order<T> _target = _Order(widget.items);
  late _Order<T> _display;
  Map<T, _Pose>? _starts;
  bool _enabled = false;
  late final _motion =
      AnimationController(vsync: this, duration: AppMotion.standard)
        ..addStatusListener((status) {
          if (status == AnimationStatus.completed) setState(_finish);
        });
  late final _progress = _motion.drive(CurveTween(curve: AppMotion.out));

  @override
  void initState() {
    super.initState();
    _display = _target;
  }

  void _finish() {
    _starts = null;
    _display = _target;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (!_enabled && _starts != null) {
      _motion.stop();
      _finish();
    }
  }

  _Pose _pose(T item, int index) {
    // A feed may repeat the same model. Keep positional identity in that case.
    if (_starts == null) return (slot: index.toDouble(), opacity: 1.0);
    final target = _target.indexes[item];
    final end = (
      slot: (target ?? index).toDouble(),
      opacity: target == null ? 0.0 : 1.0,
    );
    final start = _starts?[item];
    if (start == null) return end;
    final t = _progress.value;
    return (
      slot: lerpDouble(start.slot, end.slot, t)!,
      opacity: lerpDouble(start.opacity, end.opacity, t)!,
    );
  }

  @override
  void didUpdateWidget(ReflowGrid<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = _Order(widget.items);
    final delta = next.items.length - _target.items.length;
    if (delta == 0 && next.containsInOrder(_target)) return;
    final removing = delta < 0 && _display.containsInOrder(next);
    final inserting =
        delta > 0 &&
        next.containsInOrder(_display) &&
        _display.items.isNotEmpty &&
        (_starts != null ||
            next.indexes[_display.items.last] != _display.items.length - 1);
    if (!_enabled || !(removing || inserting)) {
      _motion.stop();
      _target = next;
      _finish();
      return;
    }

    final display = removing ? _display : next;
    final starts = Map<T, _Pose>.identity();
    for (final MapEntry(key: item, value: index) in display.indexes.entries) {
      final old = _display.indexes[item];
      starts[item] = old == null
          ? (slot: index.toDouble(), opacity: 0.0)
          : _pose(item, old);
    }
    _starts = starts;
    _target = next;
    _display = display;
    _motion.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    // SliverLayoutBuilder runs as scrolling changes the cache window. Reuse
    // the delegate and widget until the available width or direction changes.
    (double, AxisDirection)? size;
    late Widget grid;
    return SliverLayoutBuilder(
      builder: (_, constraints) {
        assert(constraints.axisDirection == AxisDirection.down);
        final current = (
          constraints.crossAxisExtent,
          constraints.crossAxisDirection,
        );
        if (size == current) return grid;
        size = current;
        final layout = widget.gridDelegate.getLayout(constraints);
        final order = _display;
        return grid = SliverGrid.builder(
          gridDelegate: widget.gridDelegate,
          itemCount: order.items.length,
          findChildIndexCallback: (key) =>
              key is ObjectKey ? order.indexes[key.value] : null,
          itemBuilder: (context, index) {
            if (_starts == null && index == order.items.length - 1) {
              widget.onEnd?.call();
            }
            final geometry = layout.getGeometryForChildIndex(index);
            final item = order.items[index];
            final key = order.unique ? ObjectKey(item) : ValueKey(index);
            final start = _starts?[item];
            final target = start == null ? index : _target.indexes[item];
            final leaving = target == null;
            final slot = (target ?? index).toDouble();
            final alpha = leaving ? 0.0 : 1.0;
            final position =
                start != null && (start.slot != slot || slot != index)
                ? _progress.drive(
                    _SlotMotion(layout, geometry, start.slot, slot),
                  )
                : const AlwaysStoppedAnimation(Offset.zero);
            final opacity = start != null && start.opacity != alpha
                ? _progress.drive(
                    Tween<double>(begin: start.opacity, end: alpha),
                  )
                : (leaving
                      ? kAlwaysDismissedAnimation
                      : kAlwaysCompleteAnimation);
            return SlideTransition(
              key: key,
              position: position,
              child: IgnorePointer(
                ignoring: leaving,
                child: ExcludeSemantics(
                  excluding: leaving,
                  child: FadeTransition(
                    opacity: opacity,
                    child: widget.itemBuilder(
                      context,
                      item,
                      geometry.crossAxisExtent,
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }
}
