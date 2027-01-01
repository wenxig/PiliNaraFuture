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

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';

typedef ImageGridInfo = ({int column, int row, Size size, double gap});
typedef ImageMenu = void Function(int index, Offset globalPosition);

/// Each child participates in Flutter's gesture arena independently. A hover
/// or second touch cannot redirect an earlier pointer to another thumbnail.
class ImageGridBuilder extends StatelessWidget {
  const ImageGridBuilder({
    super.key,
    required this.itemCount,
    required this.itemKey,
    required this.itemBuilder,
    required this.onTap,
    this.singleImage,
    this.label,
    this.onSecondaryTapUp,
    this.onLongPressStart,
  }) : assert(itemCount >= 0);

  final int itemCount;
  final Size? singleImage;
  final ValueChanged<int> onTap;
  final LocalKey Function(int) itemKey;
  final String Function(int)? label;
  final ImageMenu? onSecondaryTapUp;
  final ImageMenu? onLongPressStart;
  final Widget Function(BuildContext context, ImageGridInfo info, int index)
  itemBuilder;

  ImageGridInfo _measure(BoxConstraints constraints) {
    final available = math.min(525.0, constraints.maxWidth);
    final maxHeight = constraints.maxHeight;
    final columns = switch (itemCount) {
      1 => 1,
      2 || 4 => 2,
      _ => 3,
    };
    final rows = (itemCount + columns - 1) ~/ columns;
    // Four photos fill a two-by-two grid with the usual three-column cell.
    final units = itemCount == 2 ? 2 : 3;
    final gap = math.min(
      5.0,
      math.min(available / (units * 2 - 1), maxHeight / (rows * 2 - 1)),
    );
    final unit = (available - gap * (units - 1)) / units;
    final double width, height;
    if (itemCount == 1) {
      final original = singleImage;
      final valid = original != null && !original.isEmpty && original.isFinite;
      final aspect = valid ? original.aspectRatio : 1.0;
      final ratio = math.min(1 / aspect, Style.imgMaxRatio);
      var extent = aspect > 1.45
          ? available
          : aspect > 2 / 3
          ? 2 * unit
          : 1.5 * unit;
      if (valid && original.width > 1) {
        extent = math.min(extent, original.width);
      }
      width = math.min(extent, maxHeight / ratio);
      height = width * ratio;
    } else {
      width = height = math.min(unit, (maxHeight - gap * (rows - 1)) / rows);
    }
    return (column: columns, row: rows, size: Size(width, height), gap: gap);
  }

  @override
  Widget build(BuildContext context) {
    if (itemCount == 0) return const SizedBox.shrink();
    final longPress = onLongPressStart;
    final secondary = onSecondaryTapUp;
    final rtl = Directionality.maybeOf(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (context, constraints) {
        final info = _measure(constraints);
        if (info.size.isEmpty) return const SizedBox.shrink();
        return RepaintBoundary(
          child: CustomMultiChildLayout(
            delegate: _ImageLayout(info, itemCount, rtl),
            children: [
              for (var index = 0; index < itemCount; index++)
                LayoutId(
                  key: itemKey(index),
                  id: index,
                  child: PressTarget(
                    behavior: HitTestBehavior.opaque,
                    label: label?.call(index),
                    onTap: () => onTap(index),
                    onSecondaryTapUp: secondary == null
                        ? null
                        : (details) => secondary(index, details.globalPosition),
                    onLongPressStart: longPress == null
                        ? null
                        : (details) => longPress(index, details.globalPosition),
                    child: itemBuilder(context, info, index),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

final class _ImageLayout extends MultiChildLayoutDelegate {
  _ImageLayout(this.info, this.count, this.rtl);
  final ImageGridInfo info;
  final int count;
  final bool rtl;

  @override
  Size getSize(BoxConstraints constraints) => Size(
    info.size.width * info.column + info.gap * (info.column - 1),
    info.size.height * info.row + info.gap * (info.row - 1),
  );

  @override
  void performLayout(Size size) {
    final constraints = BoxConstraints.tight(info.size);
    for (var index = 0; index < count; index++) {
      layoutChild(index, constraints);
      final x = (info.gap + info.size.width) * (index % info.column);
      final y = (info.gap + info.size.height) * (index ~/ info.column);
      positionChild(
        index,
        Offset(rtl ? size.width - info.size.width - x : x, y),
      );
    }
  }

  @override
  bool shouldRelayout(_ImageLayout oldDelegate) =>
      info != oldDelegate.info ||
      count != oldDelegate.count ||
      rtl != oldDelegate.rtl;
}
