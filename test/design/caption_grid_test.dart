import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/design/caption_grid.dart';

SliverConstraints constraints(double width, AxisDirection direction) =>
    SliverConstraints(
      axisDirection: AxisDirection.down,
      growthDirection: GrowthDirection.forward,
      userScrollDirection: ScrollDirection.idle,
      scrollOffset: 0,
      precedingScrollExtent: 0,
      overlap: 0,
      remainingPaintExtent: 760,
      crossAxisExtent: width,
      crossAxisDirection: direction,
      viewportMainAxisExtent: 760,
      remainingCacheExtent: 760,
      cacheOrigin: 0,
    );

void main() {
  const grid = CaptionGridDelegate(
    captionExtent: 90,
    maxCrossAxisExtent: 180,
    crossAxisSpacing: 4,
    mainAxisSpacing: 8,
    childAspectRatio: 16 / 9,
  );
  test('caption height adds to cover geometry from the platform grid', () {
    const base = SliverGridDelegateWithMaxCrossAxisExtent(
      maxCrossAxisExtent: 180,
      crossAxisSpacing: 4,
      mainAxisSpacing: 8,
      childAspectRatio: 16 / 9,
    );
    for (final width in [
      0.0,
      1.0,
      179.5,
      184.0,
      184.1,
      360.0,
      412.0,
      1024.0,
      2780.0,
    ]) {
      for (final direction in [AxisDirection.right, AxisDirection.left]) {
        final limits = constraints(width, direction);
        final layout = grid.getLayout(limits);
        if (width == 0) {
          // The framework comparison delegate asserts nonzero width in debug.
          expect(layout.crossAxisCount, 1);
          expect(layout.childCrossAxisExtent, 0);
          expect(layout.childMainAxisExtent, 90);
          continue;
        }
        final cover = base.getLayout(limits);
        for (final index in [0, 1, 2, 7, 30]) {
          final actual = layout.getGeometryForChildIndex(index);
          final original = cover.getGeometryForChildIndex(index);
          expect(actual.crossAxisOffset, original.crossAxisOffset);
          expect(actual.crossAxisExtent, original.crossAxisExtent);
          expect(actual.mainAxisExtent, original.mainAxisExtent + 90);
          expect(
            actual.scrollOffset,
            closeTo(
              original.scrollOffset + 90 * (index ~/ layout.crossAxisCount),
              .0001,
            ),
          );
        }
      }
    }
  });
  test('using the same delegate after direction or scale changes preserves gutters', () {
    expect(
      grid
          .getLayout(constraints(360, .right))
          .getGeometryForChildIndex(0)
          .crossAxisOffset,
      0,
    );
    expect(
      grid
          .getLayout(constraints(360, .left))
          .getGeometryForChildIndex(0)
          .crossAxisOffset,
      182,
    );
    const larger = CaptionGridDelegate(
      captionExtent: 180,
      maxCrossAxisExtent: 180,
      crossAxisSpacing: 4,
      mainAxisSpacing: 8,
      childAspectRatio: 16 / 9,
    );
    expect(grid.shouldRelayout(grid), isFalse);
    expect(larger.shouldRelayout(grid), isTrue);
  });
}
