import 'package:pilinarafuture/domain/user_visibility.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_data_list_item.dart';
import 'package:pilinarafuture/models_new/live/live_second_list/tag.dart';
import 'package:pilinarafuture/models_new/live/rooms.dart';

class LiveSecondData implements LiveRoomPage {
  int? count;
  @override
  List<CardLiveItem>? cardList;
  List<LiveSecondTag>? newTags;

  LiveSecondData({
    this.count,
    this.cardList,
    this.newTags,
  });

  factory LiveSecondData.fromJson(
    Map<String, dynamic> json, {
    required UserVisibility visibility,
  }) => LiveSecondData(
    count: json['count'] as int?,
    cardList: (json['list'] as List<dynamic>?)
        ?.where((e) => visibility.accepts(e['uid']))
        .map((e) => CardLiveItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    newTags: (json['new_tags'] as List<dynamic>?)
        ?.map((e) => LiveSecondTag.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
