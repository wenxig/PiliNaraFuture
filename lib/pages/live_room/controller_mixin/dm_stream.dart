part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveDMStreamMixin
    on ViewModel, _LiveSCMixin, _LiveDMMixin, _LiveBlockMixin {
  late final _events = RoomEvents(
    lookup: roomSocket,
    onMessage: RoomDecoder(
      room: () => roomId,
      boardRoom: () => roomInfoH5.peek()?.roomInfo?.roomId ?? roomId,
      blocked: isBlocked,
      showMedal: () => prefs.read(K.showMedal),
      superChat: () => showSuperChat,
    ).bind(_deliver),
    onError: (_) {
      if (ownsPlayback) SmartDialog.showToast(tr('live.chatUnavailable'));
    },
  );

  late final Signal<String> title = signal('');
  final likes = Signal<int?>(null);
  final views = ListSignal(<RoomEntry>[]);
  int viewsRevision = 0;
  late final Signal<String?> onlineCount = Signal<String?>(null);
  late final Signal<String?> watchedShow = Signal<String?>(null);
  Widget get watchedWidget => SignalBuilder(
    builder: (_) {
      if (isUnstartedRoom.value) {
        return const SizedBox.shrink();
      }
      if (watchedShow.value case final watchedShow?) {
        return Text(
          watchedShow,
          style: const TextStyle(
            fontSize: 12,
            color: Colors.white,
          ),
        );
      }
      return const SizedBox.shrink();
    },
  );

  bool _chatRequested = false;
  int _likesRevision = 0;
  int _watchedRevision = 0;
  int _titleRevision = 0;
  void startLiveMsgStream() {
    if (!ownsPlayback) return;
    _chatRequested = true;
    _events.start(
      roomId,
      prefetch: (current, token) {
        if (chat.isEmpty) prefetchDM(current, token);
        if (showSuperChat && superChatMsg.peek().isEmpty) {
          getSuperChatMsg(current, token);
        }
      },
    );
  }

  void _deliver(RoomEvent event) {
    if (!ownsPlayback) return;
    switch (event) {
      case PublicMessage(:final message, :final mode, :final color):
        if (!chat.append(event) ||
            !plPlayerController.showDanmaku ||
            !plPlayerController.enableShowLiveDanmaku.value) {
          return;
        }
        danmakuController?.addDanmaku(
          DanmakuContentItem<DanmakuExtra>(
            message.text,
            rows: message.uemote?.url.isNotEmpty == true ? 2 : 1,
            images: [
              for (final part in message.images)
                (
                  start: part.start,
                  end: part.end,
                  aspectRatio: part.image.aspectRatio,
                  provider: CachedNetworkImageProvider(part.image.url),
                ),
            ],
            color: DanmakuOptions.blockColorful
                ? Colors.white
                : DmUtils.decimalToColor(color),
            type: DmUtils.getPosition(mode),
            // extra['send_from_me'] is invalid
            selfSend: isMainLogin && message.extra.mid == mid,
            extra: message.extra,
          ),
        );
      case PaidMessage(:final item):
        if (!chat.append(event)) return;
        if (!superChatMsg.peek().any((old) => old.id == item.id)) {
          superChatMsg.insert(0, item);
        }
        if (!enableFSSC) return;
        if (PlatformUtils.isAndroid && PiliAndroidHelper.isPipMode) return;
        if (plPlayerController.showDanmaku &&
            (isFullScreen || plPlayerController.isDesktopPip)) {
          fsSC.value = item.copyWith(
            endTime: math.min(
              item.endTime,
              DateTime.now().millisecondsSinceEpoch ~/ 1000 + 10,
            ),
          );
        }
      case LikesChanged(:final likes):
        _likesRevision++;
        this.likes.value = likes;
      case ViewsChanged(:final rooms):
        viewsRevision++;
        views.value = [...rooms];
      case WatchedChanged(:final text):
        _watchedRevision++;
        watchedShow.value = text;
      case AudienceChanged(:final count):
        onlineCount.value = NumUtils.numFormat(count);
      case RoomTitleChanged(:final title):
        _titleRevision++;
        this.title.value = title;
      case MedalChanged(medal: final update):
        if (isMainLogin &&
            _medals.current &&
            update.ruid != null &&
            update.ruid == (medal.peek()?.ruid ?? ruid)) {
          _readMedal++;
          medal.value = update;
        }
    }
  }

  void stopLiveMsgStream() {
    _chatRequested = false;
    _events.stop();
  }
}
