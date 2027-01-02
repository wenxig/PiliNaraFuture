import 'package:flutter/rendering.dart' show RenderProxySliver;
import 'package:flutter/widgets.dart';

/// Let the first item of a short trailing sliver reach the top of the viewport.
/// Reserve scroll range without stretching the child's paint or hit-test bounds.
class SliverViewportMinimum extends SingleChildRenderObjectWidget {
  const SliverViewportMinimum({super.key, required Widget sliver})
    : super(child: sliver);

  @override
  RenderProxySliver createRenderObject(BuildContext context) =>
      _RenderMinimum();
}

class _RenderMinimum extends RenderProxySliver {
  @override
  void performLayout() {
    super.performLayout();
    final content = geometry!;
    if (content.scrollOffsetCorrection == null &&
        constraints.viewportMainAxisExtent > content.scrollExtent) {
      geometry = content.copyWith(
        scrollExtent: constraints.viewportMainAxisExtent,
        paintOrigin: constraints.overlap,
      );
    }
  }
}
