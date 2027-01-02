import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';

/// Keep the list's actual padding and mixed item extents in one place. The
/// scroll position supplies exact content bounds, even for a multipart tail.
abstract final class EpisodeLayout {
  static const top = 7.0;
  static const single = 112.0;
  static double fixed(
    int index,
    ScrollMetrics position, {
    double extent = single,
  }) => (index * extent + top).clamp(
    position.minScrollExtent,
    position.maxScrollExtent,
  );
  static const bottom = 100.0;
  static bool hasParts(BaseEpisodeItem episode) =>
      episode is EpisodeItem && (episode.pages?.length ?? 0) > 1;
  static double height(BaseEpisodeItem episode) =>
      hasParts(episode) ? 167 : single;

  static double? offset(
    List<BaseEpisodeItem> items,
    int index, {
    required double viewport,
    required bool reversed,
    required double safeBottom,
  }) {
    if (index < 0 || index >= items.length) return null;
    var start = reversed ? bottom + safeBottom : top;
    for (var i = 0; i < index; i++) {
      start += height(items[i]);
    }
    return reversed ? start + height(items[index]) - viewport : start;
  }
}

const double kPageItemExtent = 150;

double calcPageItemOffset({
  required int index,
  required int itemCount,
  double extent = kPageItemExtent,
  required double viewportDimension,
  double separator = 0,
}) {
  if (index <= 0) return 0.0;
  final totalExtent = extent + separator;
  final halfExtent = extent / 2.0;
  final offset = math.max(
    0.0,
    index * totalExtent - halfExtent,
  );
  final remain = (itemCount - index - 1) * totalExtent;
  final total = remain + extent + halfExtent;
  if (total < viewportDimension) {
    return math.max(0.0, offset - viewportDimension + total);
  }
  return offset;
}

mixin ScrollOffsetMixin<T extends StatefulWidget> on State<T> {
  double get rowExtent => EpisodeLayout.single;
  int get itemIndex;
  int get itemCount;
  ScrollController get scrollController;

  void jumpToCurrent([_]) {
    if (!mounted || itemIndex < 0 || itemIndex >= itemCount) return;
    final position = scrollController.positions.singleOrNull;
    if (position != null && position.hasContentDimensions) {
      position.jumpTo(
        EpisodeLayout.fixed(itemIndex, position, extent: rowExtent),
      );
    }
  }
}
