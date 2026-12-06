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

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/image_grid/image_grid_view.dart'
    show ImageModel;
import 'package:flutter/gestures.dart'
    show TapGestureRecognizer, LongPressGestureRecognizer;
import 'package:flutter/rendering.dart'
    show
        ContainerRenderObjectMixin,
        MultiChildLayoutParentData,
        RenderBoxContainerDefaultsMixin,
        BoxHitTestResult,
        BoxHitTestEntry,
        RenderObjectVisitor,
        SemanticsConfiguration;
import 'package:material_ui/material_ui.dart';

const space = 5.0;
typedef ImageGridInfo = ({int column, int row, Size size});

class ImageGridBuilder extends StatelessWidget {
  const ImageGridBuilder({
    super.key,
    required this.picArr,
    required this.onTap,
    required this.onSecondaryTapUp,
    required this.onLongPressStart,
    required this.builder,
  });

  final List<ImageModel> picArr;
  final ValueChanged<int> onTap;
  final OnShowMenu? onSecondaryTapUp;
  final OnShowMenu? onLongPressStart;
  final List<Widget> Function(BuildContext context, ImageGridInfo imageGridInfo)
  builder;

  static ImageGridInfo _calcGridInfo(
    List<ImageModel> picArr,
    BoxConstraints layoutInfo,
  ) {
    final maxWidth = math.min(525.0, layoutInfo.maxWidth);
    double imageWidth;
    double imageHeight;
    final length = picArr.length;
    final isSingle = length == 1;
    final isFour = length == 4;
    if (length == 2) {
      imageWidth = imageHeight = (maxWidth - space) / 2;
    } else {
      imageHeight = imageWidth = (maxWidth - 2 * space) / 3;
      if (isSingle) {
        final img = picArr.first;
        final width = img.width;
        final height = img.height;
        final ratioWH = width / height;
        final ratioHW = height / width;
        imageWidth = ratioWH > 1.45
            ? maxWidth
            : (ratioWH >= 1 || (height > width && ratioHW < 1.5))
            ? 2 * imageWidth
            : 1.5 * imageWidth;
        if (width != 1) {
          imageWidth = math.min(imageWidth, width.toDouble());
        }
        imageHeight = imageWidth * math.min(ratioHW, Style.imgMaxRatio);
      }
    }

    final int column = isFour ? 2 : 3;
    final int row = isFour ? 2 : (length / 3).ceil();

    return (
      row: row,
      column: column,
      size: Size(imageWidth, imageHeight),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final info = _calcGridInfo(picArr, constraints);
        return _ImageGrid(
          info: info,
          onTap: onTap,
          onSecondaryTapUp: onSecondaryTapUp,
          onLongPressStart: onLongPressStart,
          children: builder(context, info),
        );
      },
    );
  }
}

class _ImageGrid extends MultiChildRenderObjectWidget {
  const _ImageGrid({
    required this.info,
    required this.onTap,
    required this.onSecondaryTapUp,
    required this.onLongPressStart,
    required super.children,
  });

  final ImageGridInfo info;
  final ValueChanged<int> onTap;
  final OnShowMenu? onSecondaryTapUp;
  final OnShowMenu? onLongPressStart;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return RenderImageGrid(
      info: info,
      onTap: onTap,
      onSecondaryTapUp: onSecondaryTapUp,
      onLongPressStart: onLongPressStart,
    );
  }

  @override
  void updateRenderObject(BuildContext context, RenderImageGrid renderObject) {
    renderObject
      ..info = info
      ..onTap = onTap
      ..onSecondaryTapUp = onSecondaryTapUp
      ..onLongPressStart = onLongPressStart;
  }
}

typedef OnShowMenu = Function(int index, Offset offset);

class RenderImageGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, MultiChildLayoutParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, MultiChildLayoutParentData> {
  RenderImageGrid({
    required this._info,
    required this.onTap,
    required OnShowMenu? onSecondaryTapUp,
    required OnShowMenu? onLongPressStart,
  }) {
    _tapGestureRecognizer.onTap = _handleOnTap;
    this.onSecondaryTapUp = onSecondaryTapUp;
    this.onLongPressStart = onLongPressStart;
  }

  ValueChanged<int> onTap;

  OnShowMenu? _onSecondaryTapUp;
  set onSecondaryTapUp(OnShowMenu? value) {
    _onSecondaryTapUp = value;
    _tapGestureRecognizer.onSecondaryTapUp = value == null
        ? null
        : _handleSecondaryTapUp;
  }

  OnShowMenu? _onLongPressStart;
  set onLongPressStart(OnShowMenu? value) {
    _onLongPressStart = value;
    if (value == null) {
      _longPressGestureRecognizer?.dispose();
      _longPressGestureRecognizer = null;
    } else {
      (_longPressGestureRecognizer ??= LongPressGestureRecognizer())
              .onLongPressStart =
          _handleLongPressStart;
    }
  }

  int? _index;

  void _handleOnTap() {
    onTap(_index!);
  }

  void _handleSecondaryTapUp(TapUpDetails details) {
    _onSecondaryTapUp!(_index!, details.globalPosition);
  }

  void _handleLongPressStart(LongPressStartDetails details) {
    _onLongPressStart!(_index!, details.globalPosition);
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! MultiChildLayoutParentData) {
      child.parentData = MultiChildLayoutParentData();
    }
  }

  ImageGridInfo _info;
  set info(ImageGridInfo value) {
    if (_info == value) return;
    _info = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final BoxConstraints constraints = this.constraints;
    final info = _info;
    final row = info.row;
    final column = info.column;
    final width = info.size.width;
    final height = info.size.height;
    final childConstraints = BoxConstraints.tightFor(
      width: width,
      height: height,
    );
    RenderBox? child = firstChild;
    while (child != null) {
      child.layout(childConstraints);
      final childParentData = child.parentData as MultiChildLayoutParentData;
      final index = childParentData.id as int;
      childParentData.offset = Offset(
        (space + width) * (index % column),
        (space + height) * (index ~/ column),
      );
      child = childParentData.nextSibling;
    }
    size = constraints.constrainDimensions(
      width * column + space * (column - 1),
      height * row + space * (row - 1),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    defaultPaint(context, offset);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    RenderBox? child = lastChild;
    while (child != null) {
      final childParentData = child.parentData as MultiChildLayoutParentData;
      final bool isHit = result.addWithPaintOffset(
        offset: childParentData.offset,
        position: position,
        hitTest: (BoxHitTestResult result, Offset transformed) {
          assert(transformed == position - childParentData.offset);
          if (child!.size.contains(transformed)) {
            result.add(BoxHitTestEntry(child, transformed));
            return true;
          }
          return false;
        },
      );
      if (isHit) {
        _index = childParentData.id as int;
        return true;
      }
      child = childParentData.previousSibling;
    }
    _index = null;
    return false;
  }

  @override
  void handleEvent(PointerEvent event, BoxHitTestEntry entry) {
    if (event is PointerDownEvent) {
      _tapGestureRecognizer.addPointer(event);
      _longPressGestureRecognizer?.addPointer(event);
    }
  }

  final _tapGestureRecognizer = TapGestureRecognizer();
  LongPressGestureRecognizer? _longPressGestureRecognizer;

  @override
  void dispose() {
    _tapGestureRecognizer
      ..onTap = null
      ..onSecondaryTapUp = null
      ..dispose();
    _longPressGestureRecognizer
      ?..onLongPressStart = null
      ..dispose();
    _longPressGestureRecognizer = null;
    _onSecondaryTapUp = null;
    _onLongPressStart = null;
    super.dispose();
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

  @override
  bool get isRepaintBoundary => true; // gif repaint
}
