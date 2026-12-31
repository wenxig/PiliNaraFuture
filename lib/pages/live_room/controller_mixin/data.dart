part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveDataMixin on ViewModel {
  final isLoaded = signal(false);
  final isUnstartedRoom = signal(false);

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
  void initialize() {
    final mainAccount = activeAccounts.main;
    heartbeat = activeAccounts.heartbeat;
    isMainLogin = mainAccount.isLogin;
    mid = mainAccount.mid;
    super.initialize();
  }

  @override
  void release() {
    danmakuController = null;
    super.release();
  }
}
