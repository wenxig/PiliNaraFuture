part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveSCMixin on ViewModel, _LiveDataMixin {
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
  void initialize() {
    if (showSuperChat) pageController = PageController();
    super.initialize();
  }

  Future<void> getSuperChatMsg(
    bool Function() current,
    CancelToken token,
  ) async {
    final res = await LiveHttp.superChatMsg(roomId, cancelToken: token);
    if (disposed || !current()) return;
    if (res.dataOrNull?.list case final list? when list.isNotEmpty) {
      final known = {for (final item in superChatMsg.peek()) item.id};
      superChatMsg.addAll(
        list.where((item) => item.id <= 0 || known.add(item.id)),
      );
    }
  }

  void clearSC() {
    superChatMsg.removeWhere((e) => e.expired);
  }

  @override
  void release() {
    pageController?.dispose();
    pageController = null;
    if (showSuperChat) {
      superChatMsg.clear();
      if (enableFSSC) fsSC.value = null;
    }
    super.release();
  }
}
