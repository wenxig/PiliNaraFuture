import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/skeleton/video_card_h.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/settings/settings.dart';

mixin GridMixin {
  late final gridDelegate = Grid.videoCardHDelegate();

  Widget get gridSkeleton => SliverGrid(
    gridDelegate: gridDelegate,
    delegate: const SliverSingleChildDelegate(
      count: 10,
      child: VideoCardHSkeleton(),
    ),
  );
}

abstract final class Grid {
  static double get smallCardWidth => prefs.read(K.smallCardWidth);

  static SliverGridDelegateWithMaxCrossAxisExtent videoCardHDelegate({
    double mainAxisExtent = 110,
  }) => SliverGridDelegateWithMaxCrossAxisExtent(
    mainAxisSpacing: 2,
    mainAxisExtent: mainAxisExtent,
    maxCrossAxisExtent: Grid.smallCardWidth * 2,
  );
}
