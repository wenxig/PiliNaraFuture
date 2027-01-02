import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/live/data/decoder.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';

import 'sample.dart';

void main() {
  bool medals = true;
  bool paid = true;
  final decoder = RoomDecoder(
    room: () => 7,
    boardRoom: () => 8,
    blocked: (text, uid) => text == 'skip' && uid == 42,
    showMedal: () => medals,
    superChat: () => paid,
  );
  RoomEvent? event(String command, Map<String, dynamic> data) =>
      decoder.decode({'cmd': command, 'data': data});
  setUp(() {
    medals = true;
    paid = true;
  });

  test('ordinary and suffixed comments keep identity, emote, reply, medal and overlay flags', () {
    for (final cmd in ['DANMU_MSG', 'DANMU_MSG:4:0:2:2:2:0']) {
      final row = decoder.decode(comment(command: cmd))! as PublicMessage;
      final msg = row.message;
      expect(
        (row.mode, row.color, msg.name, msg.text),
        (4, 123, 'viewer', 'Hi'),
      );
      expect(
        (
          msg.extra.mid,
          msg.extra.id,
          msg.extra.dmType,
          msg.extra.ts,
          msg.extra.ct,
        ),
        (42, '13', 1, 100, 'check'),
      );
      expect(
        (msg.reply?.name, msg.reply?.mid, msg.medalInfo?.ruid),
        ('a', 7, 9),
      );
      expect(msg.images.single.image.aspectRatio, 2);
    }
    medals = false;
    expect(
      (decoder.decode(comment())! as PublicMessage).message.medalInfo,
      isNull,
    );
    expect(decoder.decode(comment(text: 'skip')), isNull);
  });

  test('unknown commands and malformed siblings cannot hide later events', () {
    final events = <RoomEvent>[];
    final receive = decoder.bind(events.add);
    for (final packet in <RoomPacket>[
      {},
      {'cmd': 1},
      {'cmd': 'DANMU_MSG', 'info': <Object?>[]},
      comment(command: 'DANMU_MSG_UNKNOWN'),
      comment(extra: '[]'),
      comment(extra: '{'),
      comment(extra: 17),
      {'cmd': 'SUPER_CHAT_MESSAGE', 'data': <String, dynamic>{}},
      {
        'cmd': 'LIKE_INFO_V3_UPDATE',
        'data': <String, dynamic>{'click_count': true},
      },
      comment(),
    ]) {
      receive(packet);
    }
    expect(events.single, isA<PublicMessage>());
  });

  test(
    'typed counter, board, medal and title updates respect the active room',
    () {
      expect(
        (event('LIKE_INFO_V3_UPDATE', {'click_count': '12'})! as LikesChanged)
            .likes,
        12,
      );
      expect(
        (event('ONLINE_RANK_COUNT', {'count': 9})! as AudienceChanged).count,
        9,
      );
      expect(
        (event('WATCHED_CHANGE', {'text_large': 'seen'})! as WatchedChanged)
            .text,
        'seen',
      );
      expect(
        (event('ROOM_CHANGE', {'title': 'test'})! as RoomTitleChanged).title,
        'test',
      );
      expect(
        (event('MESSAGEBOX_USER_MEDAL_CHANGE', {
                  'uinfo_medal': <String, dynamic>{'ruid': 71},
                })!
                as MedalChanged)
            .medal
            .ruid,
        71,
      );
      final views =
          event('COLLABORATION_LIVE_INFO', {
                'show_multi_view': 1,
                'multi_view': {
                  'anchor_infos': [
                    {'room_id': 8},
                    {'room_id': 7},
                  ],
                },
              })!
              as ViewsChanged;
      expect(views.rooms.single.roomId, 7);
      expect(
        (event('COLLABORATION_LIVE_INFO', {'show_multi_view': 0})!
                as ViewsChanged)
            .rooms,
        isEmpty,
      );
    },
  );

  test('paid message visibility is evaluated at delivery', () {
    final data = <String, dynamic>{
      'id': 13,
      'uid': 1,
      'price': 10,
      'start_time': 1,
      'end_time': 2,
      'message': 'hello',
      'token': 'test',
      'ts': 2,
      'user_info': <String, dynamic>{'uname': 'a', 'face': ''},
    };
    final row = event('SUPER_CHAT_MESSAGE', data)! as PaidMessage;
    expect((row.item.roomid, row.item.id, row.item.message), (7, 13, 'hello'));
    paid = false;
    expect(event('SUPER_CHAT_MESSAGE', data), isNull);
  });
}
