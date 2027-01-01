part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveDMMixin on ViewModel, _LiveDataMixin, _LiveSCMixin, _LiveBlockMixin {
  final chatDraft = LiveChatDraft();
  final chat = ChatFeed();

  Future<void> prefetchDM(bool Function() current, CancelToken token) async {
    final res = await LiveHttp.liveRoomDmPrefetch(
      roomId: roomId,
      showMedal: prefs.read(K.showMedal),
      cancelToken: token,
    );
    if (disposed || !current()) return;
    if (res.dataOrNull case final history?) {
      chat.prepend([
        for (final message in history)
          if (!isBlocked(message.text, message.extra.mid))
            PublicMessage(message),
      ]);
    }
  }

  @override
  void release() {
    chat.dispose();
    chatDraft.reset();
    super.release();
  }
}
