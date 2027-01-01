import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/user_visibility.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/data.dart';
import 'package:pilinarafuture/models_new/live/live_second_list/data.dart';
import 'package:pilinarafuture/models_new/live/rooms.dart';

void main() {
  final visibility = UserVisibility(blocked: {3}, allowed: (uid) => uid == 3);

  test('unwrapped rooms retain their order, navigation and source-specific filters', () {
    Map<String, dynamic> room(int id) => {
      'card_type': 'small_card_v1',
      'card_data': {
        'small_card_v1': {'uid': id, 'roomid': 100 + id},
      },
    };
    final home = LiveIndexData.fromJson({
      'has_more': 1,
      'card_list': <Object?>[
        {'card_type': 'my_idol_v1'},
        room(2),
        null,
        {'card_type': 'small_card_v1'},
        {'card_type': 'banner_v2'},
        room(3),
        room(1),
      ],
    }, visibility: visibility);
    final area = LiveSecondData.fromJson({
      'list': [
        {'uid': 3, 'id': 103},
      ],
      'count': 1,
    }, visibility: visibility);
    List<int?> rooms(LiveRoomPage data) =>
        data.cardList!.map((room) => room.roomid).toList();
    expect(rooms(home), [102, 101]);
    expect(home.followItem?.cardType, 'my_idol_v1');
    expect(home.areaItem?.cardData?.areaEntranceV3, isNotNull);
    expect(home.hasMore, 1);
    expect(rooms(area), [103]);
  });
}
