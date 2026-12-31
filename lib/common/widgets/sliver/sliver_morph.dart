import 'dart:math' as math;

import 'package:flutter/rendering.dart' show RenderProxySliver, SliverGeometry;
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/list_morph.dart';

/// Retain lazy sliver layout in both axes, including during a reversal.
class SliverMorph extends StatelessWidget {
  const SliverMorph({super.key, required this.open, required this.sliver});

  final bool open;
  final Widget sliver;

  @override
  Widget build(BuildContext context) => DisclosureMotion(
    open: open,
    child: sliver,
    builder: (context, t, child) {
      if (t == 0 && !open) return const SliverToBoxAdapter();
      return SliverIgnorePointer(
        ignoring: !open,
        sliver: SliverClipRRect(
          clipper: DisclosureClipper(
            t,
            Alignment.topLeft,
            axis: Scrollable.of(context).position.axis,
          ),
          clipBehavior: t == 1 ? Clip.none : Clip.antiAlias,
          sliver: _Extent(
            progress: t,
            child: SliverOpacity(
              opacity: Curves.easeOut.transform(t),
              sliver: child,
            ),
          ),
        ),
      );
    },
  );
}

class _Extent extends SingleChildRenderObjectWidget {
  const _Extent({required this.progress, required super.child});
  final double progress;

  @override
  _RenderExtent createRenderObject(BuildContext context) =>
      _RenderExtent(progress);

  @override
  void updateRenderObject(BuildContext context, _RenderExtent renderObject) {
    renderObject.progress = progress;
  }
}

class _RenderExtent extends RenderProxySliver {
  _RenderExtent(this._progress);
  double _progress;
  set progress(double value) {
    if (_progress == value) return;
    _progress = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    super.performLayout();
    final full = geometry!;
    if (_progress == 1 || full.scrollOffsetCorrection != null) return;
    final extent = full.scrollExtent * _progress;
    final paint = math.min(
      full.paintExtent,
      calculatePaintOffset(constraints, from: 0, to: extent),
    );
    geometry = SliverGeometry(
      scrollExtent: extent,
      paintExtent: paint,
      maxPaintExtent: math.max(paint, extent),
      cacheExtent: math.min(
        full.cacheExtent,
        calculateCacheOffset(constraints, from: 0, to: extent),
      ),
      hasVisualOverflow: true,
    );
  }
}
