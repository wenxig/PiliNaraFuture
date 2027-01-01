import 'dart:convert';

import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/danmaku_msg.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/live_emote.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/uinfo_medal.dart';
import 'package:pilinarafuture/models_new/live/live_superchat/item.dart';
import 'package:pilinarafuture/models_new/live/room_board.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

/// The positional DANMU_MSG format stays at the transport boundary.
/// Skip unknown commands. Malformed siblings cannot abort the rest of a batch.
final class RoomDecoder {
  const RoomDecoder({
    required this.room,
    required this.boardRoom,
    required this.blocked,
    required this.showMedal,
    required this.superChat,
  });
  final int Function() room;
  final int Function() boardRoom;
  final bool Function(String, int) blocked;
  final bool Function() showMedal;
  final bool Function() superChat;

  void Function(RoomPacket) bind(void Function(RoomEvent) emit) => (packet) {
    if (decode(packet) case final event?) emit(event);
  };

  RoomEvent? decode(RoomPacket packet) {
    try {
      final command = packet['cmd'];
      if (command is! String) return null;
      if (command == 'DANMU_MSG' || command.startsWith('DANMU_MSG:')) {
        return _comment(packet['info']);
      }
      final data = packet['data'];
      if (data is! Map<String, dynamic>) return null;
      switch (command) {
        case 'SUPER_CHAT_MESSAGE' when superChat():
          return PaidMessage(
            SuperChatItem.fromJson(data, room(), showMedal: showMedal()),
          );
        case 'LIKE_INFO_V3_UPDATE':
          if (safeToInt(data['click_count']) case final likes?) {
            return LikesChanged(likes);
          }
        case 'COLLABORATION_LIVE_INFO':
          final rooms = data['show_multi_view'] == 1
              ? data['multi_view']
              : null;
          return ViewsChanged(
            RoomBoardData.fromJson(
              rooms is Map<String, dynamic> ? rooms : const {},
              RoomBoard.views,
              boardRoom(),
            ).entries,
          );
        case 'WATCHED_CHANGE':
          if (data['text_large'] case String text) return WatchedChanged(text);
        case 'ONLINE_RANK_COUNT':
          if (safeToInt(data['count']) case final count?) {
            return AudienceChanged(count);
          }
        case 'ROOM_CHANGE':
          if (data['title'] case String title) return RoomTitleChanged(title);
        case 'MESSAGEBOX_USER_MEDAL_CHANGE':
          if (data['uinfo_medal'] case Map<String, dynamic> medal) {
            return MedalChanged(UinfoMedal.fromJson(medal));
          }
      }
    } on FormatException {
      return null;
    } on TypeError {
      // Untrusted optional structures can have the wrong shape.
      return null;
    } on RangeError {
      return null;
    } on NoSuchMethodError {
      return null;
    }
    return null;
  }

  PublicMessage? _comment(Object? info) {
    if (info is! List || info.length <= 9) return null;
    final metadata = info[0];
    final text = info[1];
    final check = info[9];
    if (metadata is! List ||
        metadata.length <= 15 ||
        text is! String ||
        check is! Map) {
      return null;
    }
    final content = metadata[15];
    if (content is! Map || content['user'] is! Map) return null;
    final user = content['user'] as Map;
    final uid = safeToInt(user['uid']);
    if (uid == null || blocked(text, uid)) return null;

    final encoded = content['extra'];
    if (encoded is! String) return null;
    final data = jsonDecode(encoded);
    if (data is! Map<String, dynamic>) return null;
    final Object? id = data['id_str'],
        timestamp = check['ts'],
        checkToken = check['ct'];
    final name = user['base']?['name'];
    if (id == null ||
        timestamp == null ||
        checkToken == null ||
        name is! String) {
      return null;
    }
    final reply = safeToInt(data['reply_mid']);
    final overlay = metadata[13];
    final message = DanmakuMsg(
      name: name,
      text: text,
      emots: BaseEmote.parseMap(data['emots']),
      uemote: overlay is Map<String, dynamic>
          ? BaseEmote.fromJson(overlay)
          : null,
      extra: LiveDanmaku(
        id: id,
        mid: uid,
        dmType: safeToInt(data['dm_type']) ?? 0,
        ts: timestamp,
        ct: checkToken,
      ),
      reply: reply == null || reply <= 0
          ? null
          : Owner(mid: reply, name: data['reply_uname'] as String?),
      medalInfo: showMedal()
          ? UinfoMedal.lightMedal(user['medal'] as Map<String, dynamic>?)
          : null,
    );
    return PublicMessage(
      message,
      mode: safeToInt(data['mode']) ?? 1,
      color: safeToInt(data['color']) ?? 0xffffff,
    );
  }
}
