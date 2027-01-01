import 'dart:math' show max;

import 'package:flutter/rendering.dart';

/// Cover height is derived from the column width. The caption has a separate,
/// already text-scaled extent. Unlike a fixed tile height both are additive.
final class CaptionGridDelegate extends SliverGridDelegate {
  const CaptionGridDelegate({
    required this.maxCrossAxisExtent,
    required this.captionExtent,
    this.childAspectRatio = 1,
    this.mainAxisSpacing = 0,
    this.crossAxisSpacing = 0,
  }) : assert(maxCrossAxisExtent > 0),
       assert(childAspectRatio > 0),
       assert(captionExtent >= 0),
       assert(mainAxisSpacing >= 0),
       assert(crossAxisSpacing >= 0);

  final double maxCrossAxisExtent;
  final double captionExtent;
  final double childAspectRatio;
  final double mainAxisSpacing;
  final double crossAxisSpacing;

  @override
  SliverGridRegularTileLayout getLayout(SliverConstraints constraints) {
    final width = constraints.crossAxisExtent;
    final columns = max(
      1,
      (width / (maxCrossAxisExtent + crossAxisSpacing)).ceil(),
    );
    final tileWidth =
        max(0.0, width - crossAxisSpacing * (columns - 1)) / columns;
    final tileHeight = tileWidth / childAspectRatio + captionExtent;
    return SliverGridRegularTileLayout(
      crossAxisCount: columns,
      crossAxisStride: tileWidth + crossAxisSpacing,
      mainAxisStride: tileHeight + mainAxisSpacing,
      childCrossAxisExtent: tileWidth,
      childMainAxisExtent: tileHeight,
      reverseCrossAxis: axisDirectionIsReversed(constraints.crossAxisDirection),
    );
  }

  @override
  bool shouldRelayout(CaptionGridDelegate oldDelegate) =>
      oldDelegate.maxCrossAxisExtent != maxCrossAxisExtent ||
      oldDelegate.captionExtent != captionExtent ||
      oldDelegate.childAspectRatio != childAspectRatio ||
      oldDelegate.mainAxisSpacing != mainAxisSpacing ||
      oldDelegate.crossAxisSpacing != crossAxisSpacing;
}
