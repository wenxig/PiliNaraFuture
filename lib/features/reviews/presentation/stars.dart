import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';

/// The tap and drag geometry uses the same width as the five painted glyphs.
/// Cancelling a drag restores the committed score before the next gesture.
class ReviewStars extends StatelessWidget {
  const ReviewStars({
    super.key,
    required this.stars,
    this.onChanged,
    this.onPreview,
  });
  final int stars;
  final ValueChanged<int>? onChanged;
  final ValueChanged<int?>? onPreview;

  @override
  Widget build(BuildContext context) {
    final interactive = onChanged != null;
    final reduced = !interactive || MediaQuery.disableAnimationsOf(context);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final size = interactive ? 50.0 : 14.0;
    Widget row(double side) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          _Star(selected: i <= stars, side: side, animate: !reduced),
      ],
    );
    final value = stars.clamp(0, 5);
    return Semantics(
      slider: interactive,
      value: '$value / 5',
      increasedValue: interactive && value < 5 ? '${value + 1} / 5' : null,
      decreasedValue: interactive && value > 1 ? '${value - 1} / 5' : null,
      onIncrease: interactive && value < 5 ? () => onChanged!(value + 1) : null,
      onDecrease: interactive && value > 1 ? () => onChanged!(value - 1) : null,
      child: !interactive
          ? row(size)
          : SizedBox(
              width: size * 5,
              child: LayoutBuilder(
                builder: (_, constraints) {
                  final width = constraints.maxWidth;
                  if (width <= 0) return const SizedBox.shrink();
                  final side = width / 5;
                  int hit(Offset offset) =>
                      ((rtl ? width - offset.dx : offset.dx) ~/ side).clamp(
                        0,
                        4,
                      ) +
                      1;
                  void update(Offset offset) {
                    onPreview?.call(hit(offset));
                  }

                  return _RatingGesture(
                    onAccept: (point) => onChanged!(hit(point)),
                    onUpdate: update,
                    onClear: () => onPreview?.call(null),
                    child: row(side),
                  );
                },
              ),
            ),
    );
  }
}

/// Once a horizontal drag has won the arena, the recognizer also emits
/// drag-end on a platform cancellation. Only a pointer-up can commit it.
class _RatingGesture extends StatefulWidget {
  const _RatingGesture({
    required this.onAccept,
    required this.onUpdate,
    required this.onClear,
    required this.child,
  });
  final ValueChanged<Offset> onAccept;
  final ValueChanged<Offset> onUpdate;
  final VoidCallback onClear;
  final Widget child;
  @override
  State<_RatingGesture> createState() => _RatingGestureState();
}

class _RatingGestureState extends State<_RatingGesture> {
  bool _cancelled = false;
  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (_) => _cancelled = false,
    onPointerCancel: (_) {
      _cancelled = true;
      widget.onClear();
    },
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) => widget.onAccept(details.localPosition),
      onHorizontalDragStart: (details) =>
          widget.onUpdate(details.localPosition),
      onHorizontalDragUpdate: (details) =>
          widget.onUpdate(details.localPosition),
      onHorizontalDragCancel: widget.onClear,
      onHorizontalDragEnd: (details) {
        widget.onClear();
        if (!_cancelled) widget.onAccept(details.localPosition);
      },
      child: widget.child,
    ),
  );
}

class _Star extends StatelessWidget {
  const _Star({
    required this.side,
    required this.selected,
    required this.animate,
  });
  final double side;
  final bool selected;
  final bool animate;
  @override
  Widget build(BuildContext context) {
    final icon = Icon(
      selected
          ? CustomIcons.star_favorite_solid
          : CustomIcons.star_favorite_line,
      color: selected ? const Color(0xFFFFAD35) : Colors.grey,
      size: side,
    );
    if (!animate) return icon;
    return TweenAnimationBuilder<double>(
      tween: Tween(end: selected ? 1.0 : 0.0),
      duration: AppMotion.feedback,
      curve: AppMotion.out,
      child: icon,
      builder: (_, t, child) =>
          Transform.scale(scale: 1 + 0.36 * t * (1 - t), child: child),
    );
  }
}
