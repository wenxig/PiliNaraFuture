import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_data_list_item.dart';

class CardDataItem {
  final List<CardLiveItem>? list;
  final ExtraInfo? extraInfo;

  const CardDataItem({this.list, this.extraInfo});

  factory CardDataItem.fromJson(Map<String, dynamic> json) => CardDataItem(
    list: (json['list'] as List<dynamic>?)
        ?.map((e) => CardLiveItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    extraInfo: json['extra_info'] == null
        ? null
        : ExtraInfo.fromJson(json['extra_info'] as Map<String, dynamic>),
  );

  static const kAreaEntrance = CardDataItem(
    list: [
      _AreaEntrance(
        areaV2Id: 0,
        areaV2ParentId: 0,
        titleKey: 'ui_metadata.live_area.popular',
      ),
      _AreaEntrance(
        areaV2Id: 0,
        areaV2ParentId: 9,
        titleKey: 'ui_metadata.live_area.virtual_streamers',
      ),
      _AreaEntrance(
        areaV2Id: 0,
        areaV2ParentId: 14,
        titleKey: 'ui_metadata.live_area.chat_rooms',
      ),
      _AreaEntrance(
        areaV2Id: 145,
        areaV2ParentId: 1,
        titleKey: 'ui_metadata.live_area.appearance',
      ),
      _AreaEntrance(
        areaV2Id: 0,
        areaV2ParentId: 1,
        titleKey: 'ui_metadata.live_area.entertainment',
      ),
      _AreaEntrance(
        areaV2Id: 86,
        areaV2ParentId: 2,
        titleKey: 'ui_metadata.live_area.league_of_legends',
      ),
      _AreaEntrance(
        areaV2Id: 35,
        areaV2ParentId: 3,
        titleKey: 'ui_metadata.live_area.honor_of_kings',
      ),
      _AreaEntrance(
        areaV2Id: 0,
        areaV2ParentId: 5,
        titleKey: 'ui_metadata.live_area.radio',
      ),
      _AreaEntrance(
        areaV2Id: 89,
        areaV2ParentId: 2,
        titleKey: 'ui_metadata.live_area.cs2',
      ),
      _AreaEntrance(
        areaV2Id: 0,
        areaV2ParentId: 15,
        titleKey: 'ui_metadata.live_area.interactive',
      ),
      _AreaEntrance(
        areaV2Id: 0,
        areaV2ParentId: 6,
        titleKey: 'ui_metadata.live_area.single_player',
      ),
      _AreaEntrance(
        areaV2Id: 21,
        areaV2ParentId: 1,
        titleKey: 'ui_metadata.live_area.singers',
      ),
      _AreaEntrance(
        areaV2Id: 301000,
        areaV2ParentId: 301,
        titleKey: 'ui_metadata.live_area.help_me_play',
      ),
      _AreaEntrance(
        areaV2Id: 1013,
        areaV2ParentId: 1,
        titleKey: 'ui_metadata.live_area.group_live',
      ),
    ],
  );
}

/// A bundled caption, unlike a room title received from the API.
class _AreaEntrance extends CardLiveItem {
  const _AreaEntrance({
    required super.areaV2Id,
    required super.areaV2ParentId,
    required String titleKey,
  }) : _titleKey = titleKey;

  final String _titleKey;

  @override
  String get title => tr(_titleKey);
}

class ExtraInfo {
  int? totalCount;

  ExtraInfo.fromJson(Map<String, dynamic> json) {
    totalCount = json['total_count'];
  }
}
