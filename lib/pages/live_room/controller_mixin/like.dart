part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveLikeMixin on ViewModel, _LiveDataMixin {
  Timer? _likeClickTimer;
  final Signal<int> likeClickTime = signal(0);

  void _stopLiveLikeTimer() {
    _likeClickTimer?.cancel();
    _likeClickTimer = null;
  }

  void onLikeTap() {
    _stopLiveLikeTimer();
    likeClickTime.value++;
    _likeClickTimer = Timer(const Duration(milliseconds: 800), onLike);
  }

  void _flushLikes() {
    _stopLiveLikeTimer();
    if (likeClickTime.value > 0) onLike(silent: true);
  }

  Future<void> onLike({bool silent = false}) async {
    final count = likeClickTime.value;
    likeClickTime.value = 0;
    if (!isMainLogin || count == 0) return;
    final owner = _mainRevision;
    final res = await LiveHttp.liveLikeReport(
      clickTime: count,
      roomId: roomId,
      uid: mid,
      anchorId: roomInfoH5.value?.roomInfo?.uid,
    );
    if (silent || disposed || owner != _mainRevision) return;
    if (res.isSuccess) {
      SmartDialog.showToast(
        tr('pages.live_room.controller_mixin.like.showtoast_1b3f994b'),
      );
    } else {
      res.toast();
    }
  }

  @override
  void release() {
    _flushLikes();
    super.release();
  }
}
