import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/caption_grid.dart';
import 'package:pilinarafuture/design/style.dart';

abstract final class RcmdGridLayout {
  static const horizontalSpacing = Style.cardSpace / 2;
  static const margin = EdgeInsets.symmetric(horizontal: horizontalSpacing);

  static CaptionGridDelegate delegate({
    required double cardWidth,
    required TextScaler textScaler,
  }) => CaptionGridDelegate(
    mainAxisSpacing: Style.cardSpace,
    crossAxisSpacing: horizontalSpacing,
    maxCrossAxisExtent: cardWidth,
    childAspectRatio: Style.aspectRatio,
    captionExtent: textScaler.scale(90),
  );
}
