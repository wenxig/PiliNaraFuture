import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';

class SegmentModel implements Comparable<SegmentModel> {
  SegmentModel({
    required this.uuid,
    required this.segmentType,
    this.subCategory,
    required this.segment,
    required this.skipType,
  });
  final String uuid;
  final SegmentType segmentType;
  final SegmentSubCategory? subCategory;
  final (int, int) segment;
  final SkipType skipType;
  bool hasSkipped = false;

  String get displayTitle => subCategory?.title ?? segmentType.title;
  String get shortTitle => subCategory?.shortTitle ?? segmentType.shortTitle;

  /// A missing policy excludes the category. A single invalid interval must
  /// not discard the remainder of an otherwise valid response.
  static SegmentModel? tryFromItem(
    SegmentItemModel model, {
    required SkipType? Function(SegmentType) policy,
    double? minimumMs,
  }) {
    if (model.segment case [final int start, final int end, ...]
        when end >= start) {
      final resolved = SegmentType.resolveCategory(model.category);
      if (resolved == null) return null;
      final configured = policy(resolved.type);
      if (configured == null) return null;
      final short =
          minimumMs != null && (start == end || end - start < minimumMs);
      return SegmentModel(
        uuid: model.uuid,
        segmentType: resolved.type,
        subCategory: resolved.sub,
        segment: (start, end),
        skipType: short ? SkipType.showOnly : configured,
      );
    }
    return null;
  }

  @override
  int compareTo(SegmentModel other) => segment.$1.compareTo(other.segment.$1);
}

extension IntRecordExt on (int, int) {
  bool get isEq => $1 == $2;
  int get length => $2 - $1;
  bool contains(num other) => $1 <= other && other < $2;
}
