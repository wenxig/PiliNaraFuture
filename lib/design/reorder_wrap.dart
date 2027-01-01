import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';

/// Reorder a small, wrapping collection without measuring children or
/// intercepting pointer events. The caller owns the list and its keys.
class ReorderWrap<T extends Object> extends StatefulWidget {
  const ReorderWrap({
    super.key,
    required this.items,
    required this.itemKey,
    required this.buildItem,
    required this.buildFeedback,
    required this.move,
    this.onStart,
    this.enabled = true,
    this.spacing = 12,
    this.runSpacing = 8,
  });
  final List<T> items;
  final Object Function(T) itemKey;
  final Widget Function(T) buildItem;
  final Widget Function(T) buildFeedback;
  final void Function(T dragged, T anchor) move;
  final VoidCallback? onStart;
  final bool enabled;
  final double spacing, runSpacing;

  @override
  State<ReorderWrap<T>> createState() => _ReorderWrapState<T>();
}

final class _Move<T> {
  _Move(this.group, this.item);
  final Object group;
  final T item;
}

class _ReorderWrapState<T extends Object> extends State<ReorderWrap<T>> {
  final _group = Object();

  @override
  Widget build(BuildContext context) => MotionSize(
    alignment: AlignmentDirectional.topStart.resolve(
      Directionality.of(context),
    ),
    child: Wrap(
      spacing: widget.spacing,
      runSpacing: widget.runSpacing,
      children: [
        for (final (index, item) in widget.items.indexed)
          _slot(context, index, item),
      ],
    ),
  );

  Widget _slot(BuildContext context, int index, T item) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final labels = WidgetsLocalizations.of(context);
    final moveLeft = rtl ? index + 1 : index - 1;
    final moveRight = rtl ? index - 1 : index + 1;
    bool valid(int i) => widget.enabled && i >= 0 && i < widget.items.length;
    void shift(int to) {
      if (!valid(to)) return;
      widget.onStart?.call();
      widget.move(item, widget.items[to]);
    }

    final content = widget.buildItem(item);
    final id = widget.itemKey(item);
    return Semantics(
      key: ValueKey(id),
      customSemanticsActions: {
        if (valid(moveLeft))
          CustomSemanticsAction(label: labels.reorderItemLeft): () =>
              shift(moveLeft),
        if (valid(moveRight))
          CustomSemanticsAction(label: labels.reorderItemRight): () =>
              shift(moveRight),
      },
      child: CallbackShortcuts(
        bindings: {
          if (valid(moveLeft))
            const SingleActivator(
              LogicalKeyboardKey.arrowLeft,
              alt: true,
            ): () =>
                shift(moveLeft),
          if (valid(moveRight))
            const SingleActivator(
              LogicalKeyboardKey.arrowRight,
              alt: true,
            ): () =>
                shift(moveRight),
        },
        child: DragTarget<_Move<T>>(
          onWillAcceptWithDetails: (details) =>
              widget.enabled &&
              identical(details.data.group, _group) &&
              widget.itemKey(details.data.item) != id,
          onAcceptWithDetails: (details) {
            if (widget.enabled) widget.move(details.data.item, item);
          },
          builder: (context, candidates, _) {
            final moving = candidates.firstOrNull?.item;
            final from = moving == null
                ? -1
                : widget.items.indexWhere(
                    (e) => widget.itemKey(e) == widget.itemKey(moving),
                  );
            final highlight = from >= 0;
            final direction = (from < index) != rtl ? -1.0 : 1.0;
            final reduced = MediaQuery.disableAnimationsOf(context);
            return AnimatedSlide(
              duration: AppMotion.duration(context, AppMotion.press),
              curve: AppMotion.out,
              offset: highlight && !reduced
                  ? Offset(direction * .10, 0)
                  : Offset.zero,
              child: AnimatedContainer(
                duration: AppMotion.duration(context, AppMotion.press),
                curve: AppMotion.out,
                foregroundDecoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(4),
                  border: Border.all(
                    width: 2,
                    color: highlight
                        ? ColorScheme.of(context).primary
                        : Colors.transparent,
                  ),
                ),
                child: LongPressDraggable<_Move<T>>(
                  data: _Move(_group, item),
                  maxSimultaneousDrags: widget.enabled ? 1 : 0,
                  onDragStarted: widget.onStart,
                  childWhenDragging: Opacity(opacity: .25, child: content),
                  feedback: Material(
                    borderRadius: BorderRadius.circular(4),
                    elevation: 6,
                    child: widget.buildFeedback(item),
                  ),
                  child: content,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
