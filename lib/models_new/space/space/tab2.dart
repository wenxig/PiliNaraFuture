import 'package:flutter/foundation.dart' show immutable;

import 'package:pilinarafuture/domain/json_fields.dart';

class SpaceTab2 {
  final String? title;
  final String? param;
  final List<SpaceTab2Item>? items;

  const SpaceTab2({this.title, this.param, this.items});

  factory SpaceTab2.fromJson(Map<String, dynamic> json) => SpaceTab2(
    title: json['title'] as String?,
    param: json['param'] as String?,
    items: json.objects('items', SpaceTab2Item.fromJson),
  );
}

class SpaceTab2Item {
  final String? title;
  final String? param;
  final List<SpaceTab2SubItem>? items;
  final List<SpaceTabFilter>? filter;
  final int? seasonId;
  final int? seriesId;

  const SpaceTab2Item({
    this.title,
    this.param,
    this.items,
    this.filter,
    this.seasonId,
    this.seriesId,
  });

  factory SpaceTab2Item.fromJson(Map<String, dynamic> json) => SpaceTab2Item(
    title: json["title"] as String?,
    param: json["param"] as String?,
    items: json.objects('items', SpaceTab2SubItem.fromJson),
    filter: json.objects('filter', SpaceTabFilter.fromJson),
    seasonId: json['season_id'] as int?,
    seriesId: json['series_id'] as int?,
  );
}

class SpaceTab2SubItem {
  String? title;
  String? param;
  List<SpaceTabFilter>? filter;
  int? seasonId;
  int? seriesId;

  SpaceTab2SubItem.fromJson(Map<String, dynamic> json)
    : title = json["title"] as String?,
      param = json["param"] as String?,
      filter = json.objects('filter', SpaceTabFilter.fromJson),
      seasonId = json["season_id"] as int?,
      seriesId = json["series_id"] as int?;
}

@immutable
class SpaceTabFilter {
  final String? text;
  final String meta;
  final String? tabName;

  const SpaceTabFilter({
    this.text,
    this.meta = 'all',
    this.tabName,
  });

  factory SpaceTabFilter.fromJson(Map<String, dynamic> json) => SpaceTabFilter(
    text: json["text"] as String?,
    meta: json["meta"] as String? ?? 'all',
    tabName: json["tab_name"] as String?,
  );

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is SpaceTabFilter) {
      return meta == other.meta;
    }
    return false;
  }

  @override
  int get hashCode => meta.hashCode;
}
