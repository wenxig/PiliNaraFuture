part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveLikeMixin on GetxController, _LiveDataMixin {
  Timer? _likeClickTimer;
  final RxInt likeClickTime = 0.obs;

  void _stopLiveLikeTimer() {
    _likeClickTimer?.cancel();
    _likeClickTimer = null;
  }

  void onLikeTap() {
    _stopLiveLikeTimer();
    likeClickTime.value++;
    _likeClickTimer = Timer(const Duration(milliseconds: 800), onLike);
  }

  Future<void> onLike() async {
    final count = likeClickTime.value;
    likeClickTime.value = 0;
    if (!isMainLogin || count == 0) return;
    final res = await LiveHttp.liveLikeReport(
      clickTime: count,
      roomId: roomId,
      uid: mid,
      anchorId: roomInfoH5.value?.roomInfo?.uid,
    );
    if (res.isSuccess) {
      SmartDialog.showToast(
        tr('pages.live_room.controller_mixin.like.showtoast_1b3f994b'),
      );
    } else {
      res.toast();
    }
  }

  @override
  void onClose() {
    if (!isInPipMode.value) {
      _stopLiveLikeTimer();
    }
    super.onClose();
  }
}
