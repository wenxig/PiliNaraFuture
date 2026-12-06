/*
 * This file is part of PiliPlus
 *
 * PiliPlus is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * PiliPlus is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with PiliPlus.  If not, see <https://www.gnu.org/licenses/>.
 */

import 'dart:math' as math;

import 'package:flutter/rendering.dart'
    show
        ContainerRenderObjectMixin,
        MultiChildLayoutParentData,
        RenderBoxContainerDefaultsMixin,
        BoxHitTestResult,
        RenderObjectVisitor,
        SemanticsConfiguration;
import 'package:material_ui/material_ui.dart';

const kFooterId = Object();

typedef OpusGridInfo = ({
  int crossAxisCount,
  double childCrossAxisExtent,
  double childMainAxisExtent,
});

class OpusGridDelegate {
  const OpusGridDelegate({
    required this.maxCrossAxisExtent,
    this.mainAxisSpacing = 0,
    this.crossAxisSpacing = 0,
    required this.childAspectRatio,
    this.mainAxisExtent = 0,
  });

  final double maxCrossAxisExtent;
  final double mainAxisSpacing;
  final double crossAxisSpacing;
  final double childAspectRatio;
  final double mainAxisExtent;

  OpusGridInfo calcCrossAxisCount(BoxConstraints constraints) {
    final crossAxisCount = math.max(
      1,
      (constraints.maxWidth / (maxCrossAxisExtent + crossAxisSpacing)).ceil(),
    );
    final double usableCrossAxisExtent = math.max(
      0.0,
      constraints.maxWidth - crossAxisSpacing * (crossAxisCount - 1),
    );
    final double childCrossAxisExtent = usableCrossAxisExtent / crossAxisCount;
    final double childMainAxisExtent =
        mainAxisExtent + childCrossAxisExtent / childAspectRatio;
    return (
      crossAxisCount: crossAxisCount,
      childMainAxisExtent: childMainAxisExtent,
      childCrossAxisExtent: childCrossAxisExtent,
    );
  }
}

class OpusGridDelegateFixedMainAxisExtent extends OpusGridDelegate {
  const OpusGridDelegateFixedMainAxisExtent({
    required super.maxCrossAxisExtent,
    super.mainAxisSpacing,
    super.crossAxisSpacing,
    required super.mainAxisExtent,
  }) : super(childAspectRatio: 1);

  @override
  OpusGridInfo calcCrossAxisCount(BoxConstraints constraints) {
    final crossAxisCount = math.max(
      1,
      (constraints.maxWidth / (maxCrossAxisExtent + crossAxisSpacing)).ceil(),
    );
    final double usableCrossAxisExtent = math.max(
      0.0,
      constraints.maxWidth - crossAxisSpacing * (crossAxisCount - 1),
    );
    final double childCrossAxisExtent = usableCrossAxisExtent / crossAxisCount;
    return (
      crossAxisCount: crossAxisCount,
      childMainAxisExtent: mainAxisExtent,
      childCrossAxisExtent: childCrossAxisExtent,
    );
  }
}

class OpusGridBuilder extends StatelessWidget {
  const OpusGridBuilder({
    super.key,
    required this.gridDelegate,
    required this.builder,
  });

  final OpusGridDelegate gridDelegate;
  final List<Widget> Function(BuildContext context, OpusGridInfo opusGridInfo)
  builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final info = gridDelegate.calcCrossAxisCount(constraints);
        return _OpusGrid(
          info: info,
          mainAxisSpacing: gridDelegate.mainAxisSpacing,
          crossAxisSpacing: gridDelegate.crossAxisSpacing,
          children: builder(context, info),
        );
      },
    );
  }
}

class _OpusGrid extends MultiChildRenderObjectWidget {
  const _OpusGrid({
    required this.info,
    required this.mainAxisSpacing,
    required this.crossAxisSpacing,
    required super.children,
  });

  final OpusGridInfo info;
  final double mainAxisSpacing;
  final double crossAxisSpacing;

  @override
  RenderOpusGrid createRenderObject(BuildContext context) =>
      RenderOpusGrid(info, mainAxisSpacing, crossAxisSpacing);

  @override
  void updateRenderObject(BuildContext context, RenderOpusGrid renderObject) {
    if (info != renderObject.info ||
        mainAxisSpacing != renderObject.mainAxisSpacing ||
        crossAxisSpacing != renderObject.crossAxisSpacing) {
      renderObject
        ..info = info
        ..mainAxisSpacing = mainAxisSpacing
        ..crossAxisSpacing = crossAxisSpacing
        ..markNeedsLayout();
    }
  }
}

class RenderOpusGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, MultiChildLayoutParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, MultiChildLayoutParentData> {
  RenderOpusGrid(this.info, this.mainAxisSpacing, this.crossAxisSpacing);

  OpusGridInfo info;
  double mainAxisSpacing;
  double crossAxisSpacing;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! MultiChildLayoutParentData) {
      child.parentData = MultiChildLayoutParentData();
    }
  }

  @override
  void performLayout() {
    final BoxConstraints constraints = this.constraints;
    final crossAxisCount = info.crossAxisCount;
    final childWidth = info.childCrossAxisExtent;
    final childHeight = info.childMainAxisExtent;
    final childConstraints = BoxConstraints.tightFor(
      width: childWidth,
      height: childHeight,
    );
    RenderBox? child = firstChild;

    bool hasFooter = false;
    double gridHeight = 0;
    double footerHeight = 0;

    void calcGridHeight() {
      final row = ((hasFooter ? childCount - 1 : childCount) / crossAxisCount)
          .ceil();
      gridHeight = row * childHeight + crossAxisSpacing * (row - 1);
    }

    int index = 0;
    while (child != null) {
      final childParentData = child.parentData as MultiChildLayoutParentData;
      if (childParentData.id == kFooterId) {
        hasFooter = true;
        calcGridHeight();
        footerHeight =
            (child..layout(constraints.loosen(), parentUsesSize: true))
                .size
                .height;
        childParentData.offset = Offset(0, gridHeight);
        break;
      } else {
        child.layout(childConstraints);
        childParentData.offset = Offset(
          (childWidth + mainAxisSpacing) * (index % crossAxisCount),
          (childHeight + crossAxisSpacing) * (index ~/ crossAxisCount),
        );
      }
      child = childParentData.nextSibling;
      index++;
    }
    if (!hasFooter) calcGridHeight();
    size = constraints.constrainDimensions(
      constraints.maxWidth,
      gridHeight + footerHeight,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    return defaultHitTestChildren(result, position: position);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    RenderBox? child = firstChild;
    while (child != null) {
      visitor(child);
      child = (child.parentData as MultiChildLayoutParentData).nextSibling;
    }
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    config
      ..explicitChildNodes = true
      ..isSemanticBoundary = true;
  }
}
