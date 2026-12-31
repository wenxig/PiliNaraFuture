part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveSCMixin on GetxController, _LiveDataMixin {
  late final fsSC = Signal<SuperChatItem?>(null);
  late final enableFSSC = Pref.enableFullScreenSC;
  late final fsSCScale = Pref.fullScreenSCScale;
  late final fsSCOpacity = Pref.fullScreenSCOpacity;

  final superChatType = Pref.superChatType;
  late final showSuperChat = superChatType != SuperChatType.disable;
  final superChatTimeType = Pref.superChatTimeType;
  late final ListSignal<SuperChatItem> superChatMsg = ListSignal(
    <SuperChatItem>[],
  );

  late final Signal<int> pageIndex = signal(0);
  PageController? pageController;

  @override
  void onInit() {
    if (showSuperChat) pageController = PageController();
    super.onInit();
  }

  Future<void> getSuperChatMsg() async {
    final res = await LiveHttp.superChatMsg(roomId);
    if (isClosed) return;
    if (res.dataOrNull?.list case final list? when list.isNotEmpty) {
      superChatMsg.addAll(list);
    }
  }

  void clearSC() {
    superChatMsg.removeWhere((e) => e.expired);
  }

  @override
  void onClose() {
    if (!isInPipMode.value) {
      pageController?.dispose();
      pageController = null;
      if (showSuperChat) {
        superChatMsg.clear();
        if (enableFSSC) fsSC.value = null;
      }
    }
    super.onClose();
  }
}
