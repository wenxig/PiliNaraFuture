import 'package:pilinarafuture/domain/user_visibility.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_data_list_item.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_list.dart';
import 'package:pilinarafuture/models_new/live/rooms.dart';

class LiveIndexData implements LiveRoomPage {
  @override
  List<CardLiveItem>? cardList;
  int? hasMore;
  LiveCardList? followItem;
  LiveCardList? areaItem;

  LiveIndexData({
    this.cardList,
    this.hasMore,
  });

  LiveIndexData.fromJson(
    Map<String, dynamic> json, {
    required UserVisibility visibility,
  }) {
    if (json['card_list'] case final List<Object?> list) {
      for (final entry in list) {
        if (entry is! Map<String, dynamic>) continue;
        switch (entry['card_type']) {
          case 'my_idol_v1':
            followItem = LiveCardList.fromJson(entry);
          case 'area_entrance_v3':
            areaItem = LiveCardList.fromJson(entry);
          case 'small_card_v1':
            if (entry['card_data'] case {
              'small_card_v1': final Map<String, dynamic> room,
            }) {
              if (visibility.blocked.contains(room['uid'])) continue;
              (cardList ??= []).add(CardLiveItem.fromJson(room));
            }
        }
      }
    }
    areaItem ??= LiveCardList.kAreaEntrance;
    hasMore = json['has_more'] as int?;
  }
}
