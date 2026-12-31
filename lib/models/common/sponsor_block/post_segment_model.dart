import 'package:pilinarafuture/domain/media_range.dart';
import 'package:pilinarafuture/models/common/sponsor_block/action_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';

final class PostSegmentModel {
  const PostSegmentModel({
    required this.segment,
    required this.category,
    required this.actionType,
    this.subCategory,
  });
  final MediaRange segment;
  final SegmentType category;
  final SegmentSubCategory? subCategory;
  final ActionType actionType;

  PostSegmentModel.initial(double end)
    : segment = (start: 0, end: end),
      category = SegmentType.sponsor,
      actionType = ActionType.skip,
      subCategory = null;

  PostSegmentModel edit({
    MediaRange? times,
    SegmentType? type,
    SegmentSubCategory? sub,
    ActionType? action,
  }) {
    final next = type ?? category;
    final options = next.toActionType;
    final candidate = action ?? actionType;
    final selected = options.contains(candidate) ? candidate : options.first;
    final child = sub ?? subCategory;
    final range = times ?? segment;
    return PostSegmentModel(
      segment: switch (selected) {
        ActionType.full => (start: 0, end: 0),
        ActionType.poi => (start: range.start, end: range.start),
        _ => range,
      },
      category: next,
      subCategory: next.isGroup
          ? (child?.group == next ? child : next.subCategories.first)
          : null,
      actionType: selected,
    );
  }

  String get wireCategory {
    if (category.isGroup) {
      final sub = subCategory;
      if (sub != null && sub.group == category) {
        return sub.name;
      }
      return category.subCategories.first.name;
    }
    return category.name;
  }
}
