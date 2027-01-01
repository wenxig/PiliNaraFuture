part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveDataMixin on ViewModel {
  final isLoaded = signal(false);
  final isUnstartedRoom = signal(false);

  String get heroTag;
  int? ruid;
  int get roomId;
  int get mid => activeAccounts.main.mid;
  bool get isMainLogin => activeAccounts.main.isLogin;
  Account get heartbeat => activeAccounts.heartbeat;
  int _mainRevision = 0;
  bool get isHeartbeatLogin => heartbeat.isLogin;

  DanmakuController<DanmakuExtra>? danmakuController;
  PlPlayerController get plPlayerController;

  late final Signal<bool> isPortrait = signal(false);
  late final roomInfoH5 = Signal<RoomInfoH5Data?>(null);
  bool get ownsPlayback;

  bool? isPlaying;
  String? videoUrl;
  late bool isFullScreen = false;

  @override
  void release() {
    danmakuController = null;
    super.release();
  }
}
