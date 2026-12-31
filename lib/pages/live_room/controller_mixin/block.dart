part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveBlockMixin on _LiveMedalMixin {
  final _rules = RoomRules();

  Future<void> _fetchBlockRules() async {
    final room = roomId;
    medalController
      ..roomId = room
      ..targetId = ruid;

    final apply = _rules.beginRead(room);
    final res = await LiveHttp.getLiveInfoByUser(room);
    if (isControllerClosed || roomId != room) return;
    if (res case Success(:final response)) {
      if (response.medal case final medal?) {
        _handleMedalInfo(medal, isInit: true);
      }
      final shield = response.shieldInfo;
      apply(
        shield?.keywordList ?? const [],
        shield?.shieldUserList?.map((e) => e.uid) ?? const [],
      );
    }
  }

  ApplyRoomBlocks editBlockRules() => _rules.beginEdit(roomId);

  bool isBlocked(String text, Object uid) => _rules.blocks(text, uid);
}
