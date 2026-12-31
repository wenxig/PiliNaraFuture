import 'package:flutter/rendering.dart' show RenderStack;
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/list_morph.dart';

/// Both faces keep their natural line breaks throughout the transition.
class ExpandablePanel extends StatelessWidget {
  const ExpandablePanel({
    super.key,
    required this.expand,
    required this.collapsed,
    required this.expanded,
  });

  final bool expand;
  final Widget collapsed;
  final Widget expanded;

  @override
  Widget build(BuildContext context) => DisclosureMotion(
    open: expand,
    builder: (context, t, _) => ClipRRect(
      borderRadius: BorderRadius.circular(14 * (1 - t)),
      clipBehavior: t == 0 || t == 1 ? Clip.none : Clip.antiAlias,
      child: _MorphStack(
        progress: t,
        children: [
          _face(collapsed, 1 - t, !expand),
          _face(expanded, t, expand),
        ],
      ),
    ),
  );

  Widget _face(Widget child, double opacity, bool active) => ExcludeFocus(
    excluding: !active,
    child: ExcludeSemantics(
      excluding: !active,
      child: IgnorePointer(
        ignoring: !active,
        child: Opacity(
          opacity: opacity,
          child: Transform.scale(
            alignment: Alignment.topLeft,
            scale: .94 + .06 * opacity,
            child: opacity == 0 && !active ? const SizedBox.shrink() : child,
          ),
        ),
      ),
    ),
  );
}

class _MorphStack extends MultiChildRenderObjectWidget {
  const _MorphStack({required this.progress, required super.children});
  final double progress;

  @override
  _RenderMorphStack createRenderObject(BuildContext context) =>
      _RenderMorphStack(progress);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderMorphStack renderObject,
  ) {
    renderObject.progress = progress;
  }
}

class _RenderMorphStack extends RenderStack {
  _RenderMorphStack(this._progress)
    : super(alignment: Alignment.topLeft, clipBehavior: Clip.none);

  double _progress;
  set progress(double value) {
    if (_progress == value) return;
    _progress = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    super.performLayout();
    size = constraints.constrain(
      Size.lerp(firstChild!.size, lastChild!.size, _progress)!,
    );
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints.constrain(
    Size.lerp(
      firstChild!.getDryLayout(constraints.loosen()),
      lastChild!.getDryLayout(constraints.loosen()),
      _progress,
    )!,
  );
}
