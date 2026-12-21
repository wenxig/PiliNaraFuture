import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/utils/grid.dart';
import 'package:material_ui/material_ui.dart';

abstract final class RcmdGridLayout {
  static const horizontalSpacing = Style.cardSpace / 2;
  static const margin = EdgeInsets.symmetric(horizontal: horizontalSpacing);

  static SliverGridDelegateWithExtentAndRatio delegate({
    required double cardWidth,
    required TextScaler textScaler,
  }) => SliverGridDelegateWithExtentAndRatio(
    mainAxisSpacing: Style.cardSpace,
    crossAxisSpacing: horizontalSpacing,
    maxCrossAxisExtent: cardWidth,
    childAspectRatio: Style.aspectRatio,
    mainAxisExtent: textScaler.scale(90),
  );
}
