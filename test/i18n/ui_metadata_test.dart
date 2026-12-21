import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_data_item.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_list.dart';
import 'package:pilinarafuture/models_new/space_setting/privacy.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadChineseStrings);

  test(
    'fallback live area labels translate by key without changing area IDs',
    () {
      const entrance = LiveCardList.kAreaEntrance;
      final items = entrance.cardData!.areaEntranceV3!.list!;
      expect(items.map((item) => item.title), [
        '人气',
        '虚拟主播',
        '聊天室',
        '颜值',
        '娱乐',
        '英雄联盟',
        '王者荣耀',
        '电台',
        'CS2',
        '互动玩法',
        '单机游戏',
        '视频唱见',
        '帮我玩',
        '团播',
      ]);
      expect(items.map((item) => item.areaV2ParentId), [
        0,
        9,
        14,
        1,
        1,
        2,
        3,
        5,
        2,
        15,
        6,
        1,
        301,
        1,
      ]);
      expect(items.map((item) => item.areaV2Id), [
        0,
        0,
        0,
        145,
        0,
        86,
        35,
        0,
        89,
        0,
        0,
        21,
        301000,
        1013,
      ]);
    },
  );

  test('API room title is not treated as an app translation ID', () {
    const raw = 'ui_metadata.live_area.popular';
    final card = CardDataItem.fromJson({
      'list': [
        {'title': raw, 'area_v2_id': 86, 'area_v2_parent_id': 2},
      ],
    });
    expect(card.list!.single.title, raw);
  });

  test(
    'privacy labels are translated independently of wire key and inversion',
    () {
      final privacy = Privacy.fromJson({
        'fav_video': 1,
        'disable_following': 0,
        'live_playback': 0,
      });
      final first = privacy.list1.first;
      expect(
        (first.name, first.key, first.boolVal),
        ('公开我的收藏', 'fav_video', true),
      );
      final following = privacy.list1.singleWhere(
        (field) => field.key == 'disable_following',
      );
      expect(
        (following.name, following.key, following.boolVal),
        ('公开我的关注列表', 'disable_following', true),
      );
      final playback = privacy.list3.first;
      expect(
        (playback.name, playback.key, playback.boolVal),
        ('投稿视频列表中展现直播回放', 'live_playback', false),
      );
    },
  );
}
