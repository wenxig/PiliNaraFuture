part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveDMMixin on ViewModel, _LiveDataMixin, _LiveSCMixin, _LiveBlockMixin {
  final chatDraft = LiveChatDraft();

  int builtLength = 0;
  final messages = ListSignal(<dynamic>[]);
  bool get shouldRefresh => builtLength != messages.length;

  bool autoScroll = true;
  late final disableAutoScroll = signal(false);
  late final ScrollController scrollController;

  @override
  void initialize() {
    scrollController = ScrollController()..addListener(_scrollListener);
    super.initialize();
  }

  Future<void> prefetchDM(bool Function() current) async {
    final res = await LiveHttp.liveRoomDmPrefetch(
      roomId: roomId,
      showMedal: Pref.showMedal,
    );
    if (disposed || !current()) return;
    if (res case Success(:final response)) {
      if (response != null && response.isNotEmpty) {
        messages.addAll(
          response.where((item) => !isBlocked(item.text, item.extra.mid)),
        );
        scrollToBottom();
      }
    } else {
      if (kDebugMode) {
        Utils.reportError(res.toString());
      }
    }
  }

  void refreshMsgIfNeeded() {
    if (shouldRefresh) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) {
          if (!disposed) messages.notifyMutation();
        },
      );
    }
  }

  Timer? _scrollWindow;
  bool _scrollPending = false;
  void scrollToBottom() {
    if (disposed) return;
    if (_scrollWindow != null) {
      _scrollPending = true;
      return;
    }
    _scrollPending = false;
    WidgetsBinding.instance.addPostFrameCallback(_scrollToBottom);
    _scrollWindow = Timer(const Duration(milliseconds: 500), () {
      _scrollWindow = null;
      if (_scrollPending) scrollToBottom();
    });
  }

  void _scrollToBottom([_]) {
    if (!disposed && scrollController.hasClients) {
      if (disableAutoScroll.value) return;
      if (AppMotion.reduced) {
        _jumpToBottom();
        return;
      }
      scrollController.animateTo(
        scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 500),
        curve: Curves.linearToEaseOut,
      );
    }
  }

  void handleJumpToBottom() {
    disableAutoScroll.value = false;
    if (shouldRefresh) {
      messages.notifyMutation();
      WidgetsBinding.instance.addPostFrameCallback(_jumpToBottom);
    } else {
      _jumpToBottom();
    }
  }

  void _jumpToBottom([_]) {
    if (!disposed && scrollController.hasClients) {
      scrollController.jumpTo(scrollController.position.maxScrollExtent);
    }
  }

  void _scrollListener() {
    final userScrollDirection = scrollController.position.userScrollDirection;
    if (userScrollDirection == .forward) {
      disableAutoScroll.value = true;
    } else if (userScrollDirection == .reverse) {
      final pos = scrollController.position;
      if (pos.maxScrollExtent - pos.pixels <= 100 && disableAutoScroll.value) {
        disableAutoScroll.value = false;
        refreshMsgIfNeeded();
      }
    }
  }

  @override
  void release() {
    _scrollWindow?.cancel();
    messages.clear();
    chatDraft.reset();
    scrollController
      ..removeListener(_scrollListener)
      ..dispose();
    super.release();
  }
}
