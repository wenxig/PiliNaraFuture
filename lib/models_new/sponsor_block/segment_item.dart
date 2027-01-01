import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

class SegmentItemModel {
  String? cid;
  String category;
  String? actionType;
  List<int> segment;
  String uuid;
  num? videoDuration;
  int? votes;

  SegmentItemModel({
    this.cid,
    required this.category,
    this.actionType,
    required this.segment,
    required this.uuid,
    this.videoDuration,
    this.votes,
  });

  factory SegmentItemModel.fromJson(Map<String, dynamic> json) =>
      SegmentItemModel(
        cid: json["cid"] as String?,
        category: json["category"] as String,
        actionType: json["actionType"] as String?,
        segment: (json["segment"] as List)
            .map((e) => ((e as num) * 1000).round())
            .toList(),
        uuid: json["UUID"] as String,
        videoDuration: json["videoDuration"] == null
            ? null
            : (json["videoDuration"] as num) * 1000,
        votes: json["votes"] as int?,
      );

  factory SegmentItemModel.fromPgcJson(
    Map<String, dynamic> json,
    num? videoDuration,
  ) => SegmentItemModel(
    category: switch (json['clipType']) {
      'CLIP_TYPE_OP' => SegmentType.intro.name,
      'CLIP_TYPE_ED' => SegmentType.outro.name,
      _ => SegmentType.sponsor.name,
    },
    segment: [
      ((json['start'] as num) * 1000).round(),
      ((json['end'] as num) * 1000).round(),
    ],
    uuid: '',
    videoDuration: videoDuration,
  );

  Map<String, dynamic> toJson() => {
    'cid': ?cid,
    'category': category,
    'actionType': ?actionType,
    'segment': segment,
    'UUID': uuid,
    'videoDuration': ?videoDuration,
    'votes': ?votes,
  };

  factory SegmentItemModel.fromNormalizedJson(Map<String, dynamic> json) =>
      SegmentItemModel(
        cid: json["cid"] as String?,
        category: json["category"] as String,
        actionType: json["actionType"] as String?,
        segment: (json["segment"] as List).fromCast<int>(),
        uuid: json["UUID"] as String,
        videoDuration: json["videoDuration"] as num?,
        votes: json["votes"] as int?,
      );

  static List<SegmentItemModel>? fromCache(dynamic segments) {
    if (segments == null) return null;
    try {
      return (segments as List?)
          ?.map(
            (e) =>
                SegmentItemModel.fromNormalizedJson(e as Map<String, dynamic>),
          )
          .toList();
    } catch (_) {
      if (kDebugMode) rethrow;
    }
    return null;
  }
}
