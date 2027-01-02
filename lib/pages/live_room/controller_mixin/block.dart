part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveBlockMixin on _LiveMedalMixin {
  final _rules = RoomRules();

  Future<void> _fetchBlockRules() async {
    final owner = _mainRevision;
    final room = roomId;
    final revision = _medals.revision;
    final apply = _rules.beginRead(room);
    final res = await LiveHttp.getLiveInfoByUser(room);
    if (disposed || roomId != room || owner != _mainRevision) return;
    if (res case Success(:final response)) {
      if (response.medal case final medal?) {
        _roomMedal(medal, revision);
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
