import 'package:pilinarafuture/models_new/live/live_danmaku/danmaku_msg.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/uinfo_medal.dart';
import 'package:pilinarafuture/models_new/live/live_superchat/item.dart';
import 'package:pilinarafuture/models_new/live/room_board.dart';

typedef RoomPacket = Map<String, dynamic>;

sealed class RoomEvent {
  const RoomEvent();
}

sealed class ChatEntry extends RoomEvent {
  const ChatEntry();
}

final class PublicMessage extends ChatEntry {
  const PublicMessage(this.message, {this.mode = 1, this.color = 0xffffff});
  final DanmakuMsg message;
  final int mode;
  final int color;
}

final class PaidMessage extends ChatEntry {
  const PaidMessage(this.item);
  final SuperChatItem item;
}

final class LikesChanged extends RoomEvent {
  const LikesChanged(this.likes);
  final int likes;
}

final class AudienceChanged extends RoomEvent {
  const AudienceChanged(this.count);
  final int count;
}

final class WatchedChanged extends RoomEvent {
  const WatchedChanged(this.text);
  final String text;
}

final class RoomTitleChanged extends RoomEvent {
  const RoomTitleChanged(this.title);
  final String title;
}

final class ViewsChanged extends RoomEvent {
  const ViewsChanged(this.rooms);
  final List<RoomEntry> rooms;
}

final class MedalChanged extends RoomEvent {
  const MedalChanged(this.medal);
  final UinfoMedal medal;
}
