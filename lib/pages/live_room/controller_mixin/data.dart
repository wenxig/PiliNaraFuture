part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveDataMixin on GetxController {
  final isLoaded = signal(false);
  final isInPipMode = signal(false);
  final isUnstartedRoom = signal(false);

  bool get isControllerClosed => isClosed && !isInPipMode.value;

  String get heroTag;
  int? ruid;
  int get roomId;
  late final int mid;
  late final bool isMainLogin;
  late final Account heartbeat;
  bool get isHeartbeatLogin => heartbeat.isLogin;

  DanmakuController<DanmakuExtra>? danmakuController;
  PlPlayerController get plPlayerController;

  late final Signal<bool> isPortrait = signal(false);
  late final roomInfoH5 = Signal<RoomInfoH5Data?>(null);
  late List<LiveQuality> acceptQnList = [];
  late final Signal<LiveQuality?> currentQn = Signal<LiveQuality?>(
    PlatformUtils.isMobile || PlatformUtils.isLinux
        ? null
        : .fromCode(Pref.liveQuality),
  );

  bool? isPlaying;
  String? videoUrl;
  late bool isFullScreen = false;

  @override
  void onInit() {
    final mainAccount = activeAccounts.main;
    heartbeat = activeAccounts.heartbeat;
    isMainLogin = mainAccount.isLogin;
    mid = mainAccount.mid;
    super.onInit();
  }

  @override
  void onClose() {
    if (!isInPipMode.value) {
      danmakuController = null;
    }
    super.onClose();
  }
}
