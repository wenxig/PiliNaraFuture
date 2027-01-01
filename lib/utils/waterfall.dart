import 'package:flutter/rendering.dart' show SliverConstraints;
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart'
    show SliverSimpleGridDelegate;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/skeleton/dynamic_card.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_constrained_cross_axis.dart';
import 'package:pilinarafuture/design/caption_grid.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/settings/settings.dart';

mixin DynMixin {
  late final dynGridDelegate = SliverSimpleGridDelegateWithMaxCrossAxisExtent_(
    maxCrossAxisExtent: Grid.smallCardWidth * 2,
  );

  Widget buildPage(Widget child) {
    if (prefs.read(K.dynamicsWaterfallFlow)) {
      return child;
    }
    return CenteredSliverConstrainedCrossAxis(
      maxExtent: Grid.smallCardWidth * 2,
      sliver: child,
    );
  }

  late final skeDelegate = CaptionGridDelegate(
    crossAxisSpacing: 4,
    mainAxisSpacing: 4,
    maxCrossAxisExtent: Grid.smallCardWidth * 2,
    childAspectRatio: Style.aspectRatio,
    captionExtent: 50,
  );

  Widget get dynSkeleton {
    if (prefs.read(K.dynamicsWaterfallFlow)) {
      return SliverGrid(
        gridDelegate: skeDelegate,
        delegate: const SliverSingleChildDelegate(
          count: 10,
          child: DynamicCardSkeleton(),
        ),
      );
    }
    return const SliverPrototypeExtentList(
      prototypeItem: DynamicCardSkeleton(),
      delegate: SliverSingleChildDelegate(
        count: 10,
        child: DynamicCardSkeleton(),
      ),
    );
  }
}

// ignore: camel_case_types
class SliverSimpleGridDelegateWithMaxCrossAxisExtent_
    extends SliverSimpleGridDelegate {
  /// Creates a delegate that makes grid layouts with tiles that have a maximum
  /// cross-axis extent.
  ///
  /// The [maxCrossAxisExtent] argument must be greater than zero.
  SliverSimpleGridDelegateWithMaxCrossAxisExtent_({
    required this.maxCrossAxisExtent,
  }) : assert(maxCrossAxisExtent > 0);

  /// {@template fsgv.global.maxCrossAxisExtent}
  /// The maximum extent of tiles in the cross axis.
  ///
  /// This delegate will select a cross-axis extent for the tiles that is as
  /// large as possible subject to the following conditions:
  ///
  ///  - The extent evenly divides the cross-axis extent of the grid.
  ///  - The extent is at most [maxCrossAxisExtent].
  ///
  /// For example, if the grid is vertical, the grid is 500.0 pixels wide, and
  /// [maxCrossAxisExtent] is 150.0, this delegate will create a grid with 4
  /// columns that are 125.0 pixels wide.
  /// {@endtemplate}
  final double maxCrossAxisExtent;

  int? crossAxisCount;
  double? crossAxisExtent;

  @override
  int getCrossAxisCount(
    SliverConstraints constraints,
    double crossAxisSpacing,
  ) {
    final crossAxisExtent = constraints.crossAxisExtent;
    if (crossAxisCount != null && this.crossAxisExtent == crossAxisExtent) {
      return crossAxisCount!;
    }
    this.crossAxisExtent = crossAxisExtent;
    crossAxisCount = (crossAxisExtent / (maxCrossAxisExtent + crossAxisSpacing))
        .ceil();
    return crossAxisCount!;
  }

  @override
  bool shouldRelayout(
    SliverSimpleGridDelegateWithMaxCrossAxisExtent_ oldDelegate,
  ) {
    final flag = oldDelegate.maxCrossAxisExtent != maxCrossAxisExtent;
    if (flag) {
      crossAxisCount = null;
    }
    return flag;
  }
}
