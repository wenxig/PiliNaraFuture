import 'dart:convert';

import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/danmaku_msg.dart';

PublicMessage sample(Object id) => PublicMessage(
  DanmakuMsg(
    name: 'viewer',
    text: 'msg $id',
    extra: LiveDanmaku(id: id, mid: 5, dmType: 0, ts: 0, ct: ''),
  ),
);

RoomPacket comment({
  String command = 'DANMU_MSG:4:0:2:2:2:0',
  Object? extra,
  String text = 'Hi',
}) {
  final metadata = List<Object?>.filled(16, null);
  metadata[13] = <String, dynamic>{
    'url': '//image.invalid/1',
    'width': 80,
    'height': 40,
  };
  metadata[15] = <String, dynamic>{
    'user': <String, dynamic>{
      'uid': 42,
      'base': <String, dynamic>{'name': 'viewer'},
      'medal': <String, dynamic>{'is_light': 1, 'ruid': 9, 'name': 'medal'},
    },
    'extra':
        extra ??
        jsonEncode({
          'id_str': '13',
          'dm_type': 1,
          'mode': 4,
          'color': 123,
          'reply_mid': 7,
          'reply_uname': 'a',
        }),
  };
  final info = List<Object?>.filled(10, null);
  info[0] = metadata;
  info[1] = text;
  info[9] = <String, dynamic>{'ts': 100, 'ct': 'check'};
  return {'cmd': command, 'info': info};
}
