import 'dart:async' show Completer, StreamSubscription, Timer, unawaited;
import 'dart:convert' show ascii;
import 'dart:math' show max, min;

import 'package:archive/archive.dart' show getCrc32;
import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/foundation.dart'
    show
        ValueListenable,
        ValueNotifier,
        clampDouble,
        debugPrint,
        kDebugMode,
        kIsWeb,
        visibleForTesting;
import 'package:flutter/services.dart' show DeviceOrientation, HapticFeedback;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:native_device_orientation/native_device_orientation.dart';
import 'package:nativeapi/nativeapi.dart' as nativeapi show Size, Rectangle;
import 'package:path/path.dart' as path;
import 'package:screen_brightness_platform_interface/screen_brightness_platform_interface.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:window_manager/window_manager.dart';

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/design/danmaku_badge.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/domain/numbers.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/danmaku/application/segments.dart';
import 'package:pilinarafuture/features/danmaku/data/rules.dart';
import 'package:pilinarafuture/features/danmaku/data/source.dart';
import 'package:pilinarafuture/features/player/application/bandwidth.dart';
import 'package:pilinarafuture/features/player/application/seek_preview.dart';
import 'package:pilinarafuture/features/player/domain/double_tap_seek_layout.dart';
import 'package:pilinarafuture/features/player/domain/double_tap_type.dart';
import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/domain/speed_lock_hint.dart';
import 'package:pilinarafuture/features/segments/application/policy.dart';
import 'package:pilinarafuture/features/video/data/history.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/models/common/dm_chart_source.dart';
import 'package:pilinarafuture/models/common/super_resolution_type.dart';
import 'package:pilinarafuture/models/common/video/play_repeat.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models/user/danmaku_rule.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/platform/android_pip.dart';
import 'package:pilinarafuture/platform/desktop/window_controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/ios_pip.dart';
import 'package:pilinarafuture/platform/screen.dart';
import 'package:pilinarafuture/playback/audio_filters.dart';
import 'package:pilinarafuture/playback/danmaku_clock.dart';
import 'package:pilinarafuture/playback/fullscreen.dart';
import 'package:pilinarafuture/playback/listeners.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/playback/mini_player.dart';
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/progress.dart';
import 'package:pilinarafuture/playback/recovery.dart';
import 'package:pilinarafuture/playback/resume.dart';
import 'package:pilinarafuture/playback/session.dart';
import 'package:pilinarafuture/playback/source.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/playback/volume.dart';
import 'package:pilinarafuture/playback/window.dart';
import 'package:pilinarafuture/plugin/pl_player/models/auto_audio_only_state.dart';
import 'package:pilinarafuture/plugin/pl_player/models/duration.dart';
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_mode.dart';
import 'package:pilinarafuture/plugin/pl_player/models/video_fit_type.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/media.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/output.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/video.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/router/navigation.dart' show nav;
import 'package:pilinarafuture/router/route_id.dart';
import 'package:pilinarafuture/router/route_input.dart';
import 'package:pilinarafuture/services/playback_diagnostics.dart';
import 'package:pilinarafuture/services/route_stack_observer.dart';
import 'package:pilinarafuture/settings/cdn.dart';
import 'package:pilinarafuture/settings/chat_overlay.dart';
import 'package:pilinarafuture/settings/controls.dart';
import 'package:pilinarafuture/settings/playback.dart';
import 'package:pilinarafuture/settings/seek.dart';
import 'package:pilinarafuture/settings/settings.dart' show K, prefs;
import 'package:pilinarafuture/settings/sound.dart';
import 'package:pilinarafuture/settings/speeds.dart';
import 'package:pilinarafuture/settings/streams.dart';
import 'package:pilinarafuture/settings/visuals.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/asset_utils.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/extension/native_geometry_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

typedef PlayCallback = Future<void>? Function();
typedef PlayerInitCallback = Future<void> Function();

class PlPlayerController with AudioNormalizationMixin {
  late final blockConfig = SegmentPolicy(prefs);
  Player? _videoPlayerController;
  VideoController? _videoController;

  static PlPlayerController? _instance;

  final Signal<PlayerStatus> _playerStatus = Signal(.paused);
  PlayerStatus get playerStatus => _playerStatus.value;
  set playerStatus(PlayerStatus value) => _playerStatus.value = value;

  final _session = PlaybackSession(observe: appPerformance.begin);
  Signal<DataStatus> get dataStatus => _session.status;

  Duration? seekToPos;
  bool hasToasted = false;
  final Signal<bool> isSeeking = signal(false);

  final Signal<int> position = Signal<int>(0);
  final Signal<int> seekPosition = Signal<int>(0);
  int get progress => isSeeking.value ? seekPosition.value : position.value;

  int get positionInMilliseconds =>
      videoPlayerController?.state.position.inMilliseconds ?? 0;

  final Signal<int> buffered = Signal<int>(0);

  final Signal<int> duration = Signal<int>(0);

  int durationInMilliseconds = 0;

  void updateDuration(Duration value) {
    duration.value = value.inSeconds;
    durationInMilliseconds = value.inMilliseconds;
  }

  int _playerCount = 0;

  late double lastPlaybackSpeed = 1.0;
  final Signal<double> _playbackSpeed = signal(prefs.defaultSpeed);

  final _volume = PlaybackVolume(
    PlatformUtils.isDesktop ? prefs.desktopVolume : 1.0,
  );
  ReadonlySignal<double> get volume => _volume.level;
  ReadonlySignal<bool> get volumeIndicator => _volume.visible;
  final setSystemBrightness = prefs.read(K.setSystemBrightness);
  void Function()? _stopVolume;
  double? _hardwareVolume;

  final Signal<double> brightness = signal(-1.0);

  final Signal<bool> showControls = signal(false);

  final Signal<bool> longPressStatus = signal(false);

  /// 长按倍速锁定（仅当次播放生效，不持久化）
  bool speedLocked = false;

  /// 长按倍速锁定提示（六态，驱动播放器顶部 toast）
  final Signal<SpeedLockHint> speedLockHint = signal(SpeedLockHint.none);

  /// 长按中滑动越线后的预备态：松手才提交锁定/解锁
  bool _speedLockArmed = false;
  Timer? _speedLockHintTimer;

  final Signal<bool> controlsLock = signal(false);

  final _presentation = FullscreenSession(
    observe: appPerformance.begin,
    onError: (type) {
      if (kDebugMode) debugPrint('Fullscreen unavailable: $type');
    },
  );
  ReadonlySignal<bool> get isFullScreen => _presentation.fullscreen;
  late final Signal<FullscreenLayout> fullscreenLayout = signal(
    prefs.fullscreenLayout,
  );
  bool editingFullscreenLayout = false;

  bool get usesFullscreenLayout => isFullScreen.value && !isLive && !isPipMode;

  Future<void> saveFullscreenLayout(FullscreenLayout layout) async {
    await prefs.saveFullscreenLayout(layout);
    fullscreenLayout.value = layout;
  }

  // 系统原生 PiP 状态
  final Signal<bool> isNativePip = signal(false);
  bool isLive = false;

  bool _isVertical = false;

  final Signal<VideoFitType> videoFit = Signal(.contain);

  late final Signal<bool> continuePlayInBackground = signal(
    prefs.read(K.continuePlayInBackground),
  );

  final _progress = PlaybackProgress(reportWatchProgress);
  PlaybackResume get _playbackResume => _progress.resume;
  Duration? _reportedPosition;
  PlaybackBandwidth? _bandwidth;
  ValueListenable<TransferRate?> get bandwidth =>
      _bandwidth ??= PlaybackBandwidth(
        () => _videoPlayerController,
        readApplicationBytes: PlatformUtils.isAndroid
            ? () => Utils.channel.invokeMethod<int>('getAppRxBytes')
            : null,
      );

  Future<void> _openMedia(Player player, Media source, {required bool play}) {
    _reportedPosition = null;
    _bandwidth?.reset();
    return player.openMedia(source, play: play);
  }

  String? get _bvid => _progress.target?.bvid;
  int? get cid => _progress.target?.cid;
  VideoType get _videoType => _progress.target?.type ?? VideoType.ugc;
  int? roomId;
  int? width;
  int? height;

  late final tryLook =
      !activeAccounts.get(AccountType.video).isLogin && prefs.read(K.p1080);

  late DataSource dataSource;
  Media? _lastBackupMedia;
  int _backupSourceIndex = 0;
  final _recovery = PlaybackRecovery();
  Stopwatch? _startupTimer;
  Stopwatch? _bufferingTimer;
  TraceSpan? _bufferingSpan;

  void _endBuffering(Outcome outcome) {
    _bufferingSpan?.end(outcome);
    _bufferingSpan = null;
    _bufferingTimer = null;
  }

  Duration _diagnosticStartPosition = Duration.zero;
  PlaybackNotice? _lastDiagnosticError;

  Timer? _timer;

  // final Durations durations;

  String get bvid => _bvid!;

  bool isCurrentLiveSource(int room) =>
      identical(_instance, this) &&
      _videoPlayerController != null &&
      isLive &&
      roomId == room &&
      cid == null &&
      dataStatus.peek() == DataStatus.loaded;

  bool isCurrentVideoSource({required String bvid, required int cid}) =>
      dataStatus.value == DataStatus.loaded && _bvid == bvid && this.cid == cid;

  /// 是否仍指向指定视频源（不要求 DataStatus.loaded，用于停播/抢占守卫，
  /// 避免加载或缓冲切换期间漏暂停旧视频）。
  bool matchesVideoSource({
    required String bvid,
    required int cid,
  }) => !isLive && _bvid == bvid && this.cid == cid;

  /// 视频播放速度
  double get playbackSpeed => _playbackSpeed.value;

  // 长按倍速
  double get longPressSpeed => prefs.holdSpeed;

  /// [videoPlayerController] instance of Player
  Player? get videoPlayerController => _videoPlayerController;

  /// [videoController] instance of Player
  VideoController? get videoController => _videoController;

  bool isMuted = false;

  /// 听视频
  late final Signal<bool> onlyPlayAudio = signal(false);

  /// 后台自动只听音频状态机
  AutoAudioOnlyState _autoAudioState = AutoAudioOnlyState.idle;
  Timer? _autoAudioOnlyTimer;
  bool _audioReopened = false;
  AppLifecycleState? _lastAppLifecycleState;
  bool _autoAudioRestoreInProgress = false;
  int _autoAudioRestoreGeneration = 0;
  Timer? _autoAudioRestoreTimer;
  StreamSubscription<VideoParams>? _autoAudioRestoreSubscription;
  Completer<bool>? _autoAudioRestoreCompleter;
  final Signal<bool> suppressBufferingIndicator = signal(false);

  /// 自动恢复需要重初始化的回调（视频→playerInit，直播→queryLiveUrl）
  PlayerInitCallback? onNeedsPlayerInit;

  /// 镜像
  late final Signal<bool> flipX = signal(false);

  late final Signal<bool> flipY = signal(false);

  final Signal<bool> isBuffering = signal(true);

  /// 全屏方向
  // ignore: unnecessary_getters_setters
  bool get isVertical => _isVertical;

  set isVertical(bool value) {
    _isVertical = value;
  }

  /// 弹幕开关
  late final Signal<bool> enableShowDanmaku = signal(
    prefs.read(K.enableShowDanmaku),
  );
  late final Signal<bool> enableShowLiveDanmaku = signal(
    prefs.read(K.enableShowLiveDanmaku),
  );
  Signal<bool> get enableShowDanmakuAdaptive =>
      isLive ? enableShowLiveDanmaku : enableShowDanmaku;

  late final bool autoPiP = prefs.read(K.autoPiP);
  bool get isPipMode =>
      isNativePip.value ||
      (PlatformUtils.isAndroid && PiliAndroidHelper.isPipMode) ||
      (PlatformUtils.isDesktop && isDesktopPip);
  late bool isDesktopPip = false;
  late nativeapi.Size _lastMinSize;
  late nativeapi.Rectangle _lastWindowBounds;
  static nativeapi.Rectangle? _lastPipBounds;

  nativeapi.Rectangle _adjustPipBounds(
    nativeapi.Rectangle lastRect,
    nativeapi.Size size,
    double aspectRatio,
  ) {
    final lastSize = lastRect.size;
    final lastOrientation = lastSize.orientation;
    final orientation = size.orientation;

    if (lastOrientation != orientation) {
      final double width, height;
      switch (orientation) {
        case .portrait:
          if (lastSize.width > size.height) {
            height = min(lastSize.width, _lastWindowBounds.size.height);
            width = height * aspectRatio;
          } else {
            height = size.height;
            width = size.width;
          }
        case .landscape:
          if (lastSize.height > size.width) {
            width = lastSize.height;
            height = width / aspectRatio;
          } else {
            height = size.height;
            width = size.width;
          }
      }

      return _lastPipBounds = nativeapi.Rectangle(
        x: lastRect.x,
        y: lastRect.y,
        width: width,
        height: height,
      );
    }
    return _lastPipBounds = nativeapi.Rectangle(
      x: lastRect.x,
      y: lastRect.y,
      width: lastSize.width,
      height: lastSize.width / aspectRatio,
    );
  }

  bool updatePipBounds(Window window) {
    if (isDesktopPip) {
      _lastPipBounds = window.bounds;
      return true;
    }
    return false;
  }

  late final showWindowTitleBar = prefs.read(K.showWindowTitleBar);
  late final Signal<bool> isAlwaysOnTop = signal(false);
  void setAlwaysOnTop(bool value, {Window? window}) {
    window ??= WindowController.instance.window;
    if (window == null) return;

    isAlwaysOnTop.value = value;
    window.isAlwaysOnTop = value;
  }

  void exitDesktopPip() {
    final window = WindowController.instance.window;
    if (window == null) return;

    isDesktopPip = false;
    if (showWindowTitleBar) window.titleBarStyle = .normal;
    window
      ..minimumSize = _lastMinSize
      ..bounds = _lastWindowBounds
      ..aspectRatio = 0;
    setAlwaysOnTop(false, window: window);
  }

  void enterDesktopPip() {
    final window = WindowController.instance.window;
    if (window == null) return;

    if (isFullScreen.value) return;

    isDesktopPip = true;

    _lastMinSize = window.minimumSize;
    _lastWindowBounds = window.bounds;

    if (showWindowTitleBar) window.titleBarStyle = .hidden;

    const shortSide = 280.0;
    const minShortSide = 160.0;
    final nativeapi.Size size;
    final nativeapi.Size minimumSize;
    final state = videoPlayerController!.state;
    int width = state.width;
    int height = state.height;
    if (width == 0) width = this.width ?? 16;
    if (height == 0) height = this.height ?? 9;
    final aspectRatio = width / height;
    if (height > width) {
      size = nativeapi.Size(width: shortSide, height: shortSide / aspectRatio);
      minimumSize = nativeapi.Size(
        width: minShortSide,
        height: minShortSide / aspectRatio,
      );
    } else {
      size = nativeapi.Size(width: shortSide * aspectRatio, height: shortSide);
      minimumSize = nativeapi.Size(
        width: minShortSide * aspectRatio,
        height: minShortSide,
      );
    }

    window.minimumSize = minimumSize;
    setAlwaysOnTop(true, window: window);
    if (_lastPipBounds != null) {
      window.bounds = _adjustPipBounds(_lastPipBounds!, size, aspectRatio);
    } else {
      window.contentSize = size;
    }
    window.aspectRatio = aspectRatio;
  }

  void toggleDesktopPip() {
    if (isDesktopPip) {
      exitDesktopPip();
    } else {
      enterDesktopPip();
    }
  }

  late bool _isAutoEnterPip = false;
  bool get isAutoEnterPip => _isAutoEnterPip;

  static bool get _isCurrVideoPage => routeStackObserver.exposedPage.isPlayback;

  Object? _window;
  bool get hasMiniPlayer => _window != null;

  /// Keep native auto-PiP policy independent of either UI surface. Closing an
  /// old window cannot release one that replaced it during the same frame.
  void Function() attachMiniPlayer() {
    final token = _window = Object();
    return () {
      if (identical(_window, token)) _window = null;
    };
  }

  void enterPip({bool autoEnter = false}) {
    if (videoPlayerController case NativePlayer(:final state)) {
      if (PlatformUtils.isIOS) {
        if (videoController?.id.value case final textureId?) {
          IOSPipHelper.enter(
            textureId,
            width: state.width == 0 ? width : state.width,
            height: state.height == 0 ? height : state.height,
            autoEnter: autoEnter,
            state: _iosPipState(state),
          );
        }
        return;
      }
      enterAndroidPip(
        autoEnter: autoEnter,
        width: state.width == 0 ? width : state.width,
        height: state.height == 0 ? height : state.height,
        isLive: isLive,
        isPlaying: playerStatus.isPlaying,
      );
    }
  }

  void disableAutoEnterPip() => _disableAutoEnterPip();

  void _disableAutoEnterPip() {
    if (_isAutoEnterPip) {
      if (PlatformUtils.isIOS) {
        IOSPipHelper.disableAutoEnter();
      } else {
        PiliAndroidHelper.disableAutoEnterPip();
      }
    }
  }

  Map<String, Object> _iosPipState(PlayerState state, [Duration? position]) {
    return {
      'isPlaying': playerStatus.isPlaying,
      'isBuffering': isBuffering.value,
      'isLive': isLive,
      'position': (position ?? state.position).inMilliseconds,
      'duration': durationInMilliseconds,
      'speed': state.rate,
    };
  }

  void _updateIOSPip([Duration? position]) {
    if (PlatformUtils.isIOS && IOSPipHelper.needsUpdate) {
      if (_videoPlayerController case final player?) {
        IOSPipHelper.update(_iosPipState(player.state, position));
      }
    }
  }

  // 弹幕相关配置
  late final enableTapDm = PlatformUtils.isMobile && prefs.read(K.enableTapDm);
  late final enableTwoFingerDoubleTapDm =
      PlatformUtils.isMobile && prefs.read(K.enableTwoFingerDoubleTapDm);
  RuleFilter get filters => danmakuRules.current;
  // 关联弹幕控制器
  DanmakuController<DanmakuExtra>? danmakuController;

  final danmakuClock = DanmakuClock();

  (int, int)? _danmakuLikeScope;
  final _videoDanmaku = <int, VideoDanmaku>{};

  VideoDanmaku videoDanmaku(
    int cid,
    int id,
    String mid, {
    int like = 0,
    bool isHot = false,
  }) {
    VideoDanmaku create() => DanmakuBadge(
      cid: cid,
      account: activeAccounts.revision,
      id: id,
      mid: mid,
      like: like,
      isHot: isHot,
    );
    if (id <= 0) return create();
    final scope = (cid, activeAccounts.revision);
    if (_danmakuLikeScope != scope) {
      _videoDanmaku.clear();
      _danmakuLikeScope = scope;
    }
    return _videoDanmaku.putIfAbsent(id, create);
  }

  /// 弹幕遮挡区（弹幕层坐标系）。PLVideoPlayer 的几何驱动写入，PlDanmaku 消费；
  /// 两端都以此对象为交接点，画布重建（切 P）时 PlDanmaku 从这里补读。
  final ValueNotifier<Path?> danmakuMaskPath = ValueNotifier(null);
  bool _showDanmaku = true;
  bool get showDanmaku => _showDanmaku;
  set showDanmaku(bool value) {
    if (_showDanmaku == value) return;
    _showDanmaku = value;
    if (!isLive) danmakuClock.refresh(positionInMilliseconds);
  }

  Set<int> dmState = <int>{};
  final DanmakuSegments segments = playbackSegments();
  final fullDanmakuSettings = signal(0);
  late final fullDanmaku = signal(prefs.read(K.fullDanmaku));
  String get midHash => getCrc32(
    ascii.encode(activeAccounts.main.mid.toString()),
    0,
  ).toRadixString(16);
  late final Signal<double> danmakuOpacity = signal(
    prefs.read(K.danmakuOpacity),
  );

  List<double> get speedList => prefs.speedList;
  bool get enableAutoLongPressSpeed => prefs.read(K.enableAutoLongPressSpeed);
  late final showControlDuration = prefs.read(K.enableLongShowControl)
      ? const Duration(seconds: 30)
      : const Duration(seconds: 3);
  // 字幕
  late double subtitleFontScale = prefs.read(K.subtitleFontScale);
  late double subtitleFontScaleFS = prefs.read(K.subtitleFontScaleFS);
  late int subtitlePaddingH = prefs.read(K.subtitlePaddingH);
  int? tmpSubtitlePaddingB;
  late int subtitlePaddingB = prefs.read(K.subtitlePaddingB);
  late double subtitleBgOpacity = prefs.read(K.subtitleBgOpacity);
  final bool showVipDanmaku = prefs.read(K.showVipDanmaku); // loop unswitching
  late double subtitleStrokeWidth = prefs.read(K.subtitleStrokeWidth);
  late int subtitleFontWeight = prefs.read(K.subtitleFontWeight);
  // 副字幕(位置边距与主字幕共用)
  late double subtitleSecondaryFontScale = prefs.read(
    K.subtitleSecondaryFontScale,
  );
  late double subtitleSecondaryFontScaleFS = prefs.read(
    K.subtitleSecondaryFontScaleFS,
  );
  late double subtitleSecondaryBgOpacity = prefs.read(
    K.subtitleSecondaryBgOpacity,
  );
  late double subtitleSecondaryStrokeWidth = prefs.read(
    K.subtitleSecondaryStrokeWidth,
  );
  late int subtitleSecondaryFontWeight = prefs.read(
    K.subtitleSecondaryFontWeight,
  );
  late double subtitleSecondarySpacing = prefs.read(K.subtitleSecondarySpacing);

  // settings
  late final showFSActionItem = prefs.read(K.showFSActionItem);
  late final enableShrinkVideoSize = prefs.read(K.enableShrinkVideoSize);
  late final enablePinchRotate = prefs.read(K.enablePinchRotate);
  late final darkVideoPage = prefs.read(K.darkVideoPage);
  late final enableSlideVolumeBrightness = prefs.read(
    K.enableSlideVolumeBrightness,
  );
  late final enableSlideFS = prefs.read(K.enableSlideFS);
  late final enableScrollVolume = prefs.read(K.enableScrollVolume);
  late final enableDragSubtitle = prefs.read(K.enableDragSubtitle);
  Duration get fastBackwardDuration =>
      Duration(seconds: prefs.doubleTapBackwardDuration);
  Duration get fastForwardDuration =>
      Duration(seconds: prefs.doubleTapForwardDuration);
  int get doubleTapBackwardInSeconds => prefs.doubleTapBackwardDuration;
  bool get enableTwoFingerTapPause => prefs.read(K.enableTwoFingerTapPause);
  DoubleTapSeekLayout get doubleTapSeekLayout => prefs.doubleTapLayout;

  late final horizontalSeasonPanel = prefs.read(K.horizontalSeasonPanel);
  late final preInitPlayer = prefs.read(K.preInitPlayer);
  late final showRelatedVideo = prefs.read(K.showRelatedVideo);
  late final showVideoReply = prefs.read(K.showVideoReply);
  late final showBangumiReply = prefs.read(K.showBangumiReply);
  late final reverseFromFirst = prefs.read(K.reverseFromFirst);
  late final horizontalPreview = prefs.read(K.horizontalPreview);
  DmChartSource get dmChartSource => prefs.dmChartSource;
  bool get showDmChart => dmChartSource.isEnabled;
  late final showViewPoints = prefs.read(K.showViewPoints);
  late final showFsScreenshotBtn = prefs.read(K.showFsScreenshotBtn);
  late final showFsLockBtn = prefs.read(K.showFsLockBtn);
  late final showFsLockBtnRight = prefs.read(K.showFsLockBtnRight);
  late final lockFsRotation = prefs.read(K.lockFsRotation);
  late final keyboardControl = prefs.read(K.keyboardControl);
  late final uiScale = prefs.uiScale;

  late final bool autoEnterFullScreen = prefs.read(K.enableAutoEnter);
  late final bool autoExitFullscreen = prefs.read(K.enableAutoExit);
  late final bool autoPlayEnable = prefs.read(K.autoPlayEnable);
  late final bool enableVerticalExpand = prefs.read(K.enableVerticalExpand);
  late final bool pipNoDanmaku = prefs.read(K.pipNoDanmaku);

  late final bool tempPlayerConf = prefs.read(K.tempPlayerConf);

  static const int videoPictureParameterMin = -100;
  static const int videoPictureParameterMax = 100;
  static const int audioDelayMin = -1000;
  static const int audioDelayMax = 1000;
  static const int audioDelayStep = 10;
  static const Duration _videoPictureSaveDelay = Duration(milliseconds: 300);

  late final Signal<int> videoBrightness = signal(
    (tempPlayerConf ? 0 : prefs.videoBrightness),
  );
  late final Signal<int> videoContrast = signal(
    (tempPlayerConf ? 0 : prefs.videoContrast),
  );
  late final Signal<int> videoSaturation = signal(
    (tempPlayerConf ? 0 : prefs.videoSaturation),
  );
  late final Signal<int> videoGamma = signal(
    (tempPlayerConf ? 0 : prefs.videoGamma),
  );
  late final Signal<int> videoHue = signal(
    (tempPlayerConf ? 0 : prefs.videoHue),
  );
  late final Signal<int> audioDelayMs = signal(
    (tempPlayerConf ? 0 : prefs.audioDelayMs),
  );
  Timer? _videoPictureSaveTimer;

  late int? cacheVideoQa = PlatformUtils.isMobile || PlatformUtils.isLinux
      ? null
      : prefs.defaultVideoQa;
  late int cacheAudioQa = prefs.defaultAudioQa;
  bool enableHeart = true;
  late final String? hwdec = prefs.videoDecoder;

  late final progressType = prefs.btmProgressBehavior;
  late final enableQuickDouble = prefs.read(K.enableQuickDouble);
  late final fullScreenGestureReverse = prefs.read(K.fullScreenGestureReverse);

  late final isRelative = prefs.read(K.useRelativeSlide);
  late final offset = isRelative
      ? prefs.read(K.sliderDuration) / 100
      : prefs.read(K.sliderDuration) * 1000;

  num get sliderScale => isRelative ? durationInMilliseconds * offset : offset;

  // 播放顺序相关
  late PlayRepeat playRepeat = prefs.read(K.playRepeat);

  TextStyle _buildSubtitleStyle({
    required double fontScale,
    required double fontScaleFS,
    required int fontWeight,
    required double bgOpacity,
  }) => TextStyle(
    height: 1.5,
    fontSize: 16 * (isFullScreen.value ? fontScaleFS : fontScale),
    letterSpacing: 0.1,
    wordSpacing: 0.1,
    color: Colors.white,
    fontWeight: FontWeight.values[fontWeight],
    backgroundColor: bgOpacity == 0
        ? null
        : Colors.black.withValues(alpha: bgOpacity),
  );

  TextStyle get subTitleStyle => _buildSubtitleStyle(
    fontScale: subtitleFontScale,
    fontScaleFS: subtitleFontScaleFS,
    fontWeight: subtitleFontWeight,
    bgOpacity: subtitleBgOpacity,
  );

  TextStyle get subTitleSecondaryStyle => _buildSubtitleStyle(
    fontScale: subtitleSecondaryFontScale,
    fontScaleFS: subtitleSecondaryFontScaleFS,
    fontWeight: subtitleSecondaryFontWeight,
    bgOpacity: subtitleSecondaryBgOpacity,
  );

  late final Signal<SubtitleViewConfiguration> subtitleConfig = signal(
    getSubConfig,
  );
  VideoIdentity? _activeVideoContextKey;

  SubtitleViewConfiguration get getSubConfig {
    final subTitleStyle = this.subTitleStyle;
    final secondaryStyle = subTitleSecondaryStyle;

    // 无背景时用描边保证可读性,主副字幕各自独立
    TextStyle? strokeOf(TextStyle base, double bgOpacity, double strokeWidth) =>
        bgOpacity == 0
        ? base.copyWith(
            color: null,
            background: null,
            backgroundColor: null,
            foreground: Paint()
              ..color = Colors.black
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth,
          )
        : null;

    return SubtitleViewConfiguration(
      style: subTitleStyle,
      strokeStyle: strokeOf(
        subTitleStyle,
        subtitleBgOpacity,
        subtitleStrokeWidth,
      ),
      secondaryStyle: secondaryStyle,
      secondaryStrokeStyle: strokeOf(
        secondaryStyle,
        subtitleSecondaryBgOpacity,
        subtitleSecondaryStrokeWidth,
      ),
      spacing: subtitleSecondarySpacing,
      padding: EdgeInsets.only(
        left: subtitlePaddingH.toDouble(),
        right: subtitlePaddingH.toDouble(),
        bottom: subtitlePaddingB.toDouble(),
      ),
      textScaleFactor: 1,
    );
  }

  void updateSubtitleStyle() {
    subtitleConfig.value = getSubConfig;
  }

  void onUpdatePadding(EdgeInsets padding) {
    tmpSubtitlePaddingB = null;
    subtitlePaddingB = padding.bottom.round().clamp(0, 200);
    updateSubtitleStyle();
    putSubtitleSettings();
  }

  static PlPlayerController? get instance => _instance;

  static bool instanceExists() {
    return _instance != null;
  }

  static void setPlayCallBack(
    PlayCallback callback, {
    required MediaOwner playOwner,
  }) {
    if (_decoderSlot.activate(playOwner)) _instance?._handoff();
    _playCallBack = callback;
    claimPlayback(playOwner);
  }

  static void releaseOwner(MediaOwner owner) {
    if (_decoderSlot.release(owner)) {
      _instance?._handoff();
      _playCallBack = null;
    }
    releasePlayback(owner);
  }

  void _handoff() {
    _session.handoff();
    _interruptAutoAudioRestore();
    _recovery.reset();
  }

  static final _decoderSlot = MediaSlot();
  static MediaOwner? get playOwner => _decoderSlot.owner;
  static int get ownerRevision => _decoderSlot.revision;
  static PlayCallback? _playCallBack;

  static Future<void>? playIfExists() {
    if (_instance != null && !(_instance!.playerStatus.isPlaying)) {
      return _instance!.play();
    }
    return _playCallBack?.call();
  }

  // try to get PlayerStatus
  static PlayerStatus? getPlayerStatusIfExists() {
    return _instance?.playerStatus;
  }

  static Future<void>? pauseIfExists({
    bool notify = true,
    bool isInterrupt = false,
  }) {
    final player = _instance;
    if (player != null &&
        (player.playerStatus.isPlaying ||
            player.processing ||
            player._session.reopening)) {
      return player.pause(notify: notify, isInterrupt: isInterrupt);
    }
    return null;
  }

  static Future<void>? seekToIfExists(Duration position) {
    return _instance?.seekTo(position);
  }

  static double? getVolumeIfExists() {
    return _instance?.volume.value;
  }

  static Future<void>? setVolumeIfExists(
    double volumeNew, {
    bool showIndicator = true,
  }) {
    return _instance?.setVolume(volumeNew, showIndicator: showIndicator);
  }

  bool visible = true;

  DeviceOrientation? _orientation;
  late final checkIsAutoRotate = PlatformUtils.isAndroid && mode != .gravity;
  StreamSubscription<OrientationParams>? _orientationListener;
  OrientationParams? _pendingLayoutOrientation;

  void finishFullscreenLayoutEditing({required bool applyOrientation}) {
    editingFullscreenLayout = false;
    final pending = _pendingLayoutOrientation;
    _pendingLayoutOrientation = null;
    if (applyOrientation && pending != null) {
      _onOrientationChanged(pending);
    }
  }

  void _stopOrientationListener() {
    _orientationListener?.cancel();
    _orientationListener = null;
  }

  void _onOrientationChanged(OrientationParams param) {
    _orientation = param.orientation;
    if (editingFullscreenLayout) {
      _pendingLayoutOrientation = param;
      return;
    }

    if (PlatformUtils.isIOS && !visible) return;
    if (controlsLock.value) return;
    final orientation = param.orientation;
    final isFullScreen = this.isFullScreen.value;
    if (checkIsAutoRotate &&
        param.isAutoRotate != true &&
        (!isFullScreen ||
            _isVertical ||
            orientation == .portraitUp ||
            orientation == .portraitDown)) {
      return;
    }
    switch (orientation) {
      case .portraitUp:
        if (!horizontalScreen && !_isVertical && isFullScreen) {
          if (!isManualFS) {
            triggerFullScreen(status: false, orientation: orientation);
          }
        } else {
          portraitUpMode();
        }
      case .portraitDown:
        if (!horizontalScreen) return;
        portraitDownMode();
      case .landscapeLeft:
        if (controlsLock.value && (lockFsRotation || _isVertical)) return;
        if (!horizontalScreen && !isFullScreen) {
          triggerFullScreen(orientation: orientation, isManualFS: false);
        } else {
          landscapeLeftMode();
        }
      case .landscapeRight:
        if (controlsLock.value && (lockFsRotation || _isVertical)) return;
        if (!horizontalScreen && !isFullScreen) {
          triggerFullScreen(orientation: orientation, isManualFS: false);
        } else {
          landscapeRightMode();
        }
    }
  }

  /// Shorts 自行管理播放器和订阅，仅向弹幕层转发播放事件。
  PlPlayerController.forShorts(Player player, int videoCid, Duration total)
    : _videoPlayerController = player {
    _progress.bind(ProgressVideo(cid: videoCid));
    _playerCount = 1;
    enableHeart = false;
    updateDuration(total);
    _playbackSpeed.value = player.state.rate;
    playerStatus = player.state.playing ? .playing : .paused;
  }

  void syncShortsPlaying(bool playing) {
    playerStatus = playing ? .playing : .paused;
    _statusListeners.emit(playerStatus);
  }

  void syncShortsPosition(Duration value) {
    if (value >= Duration.zero) _reportedPosition = value;
    danmakuClock.sample(value);
    _positionListeners.emit(value);
  }

  void detachShorts() {
    _volume.close();
    _session.close();
    _bandwidth?.dispose();
    _bandwidth = null;
    segments.close();
    _playerCount = 0;
    _videoPlayerController = null;
    danmakuClock.close();
    _positionListeners.clear();
    _statusListeners.clear();
    danmakuMaskPath.dispose();
  }

  @visibleForTesting
  PlPlayerController.forTesting(Player player, {int playerCount = 1})
    : _videoPlayerController = player {
    _playerCount = playerCount;
    enableHeart = false;
    _startListeners(player);
  }

  void _syncDesktopVolume() {
    final level = prefs.desktopVolume;
    if (volume.peek().toPrecision(3) == level) return;
    if (!_volume.synchronize(level)) return;
    setVolumeCapped(
      _videoPlayerController,
      level,
      reapplyFilters: applyAudioNormalization,
    );
  }

  PlPlayerController._() {
    if (PlatformUtils.isDesktop) {
      _stopVolume = prefs.observe({K.desktopVolume: _syncDesktopVolume});
    } else if (PlatformUtils.isMobile) {
      _listenForVolumeKeys();
    }
    if (PlatformUtils.isMobile && !DeviceUtils.isChromeOS) {
      _orientationListener = NativeDeviceOrientationPlatform.instance
          .onOrientationChanged(
            checkIsAutoRotate: checkIsAutoRotate,
            angleDegrees: PlatformUtils.isAndroid
                ? prefs.read(K.angleDegrees)
                : null,
          )
          .listen(_onOrientationChanged);
    }

    if (!activeAccounts.heartbeat.isLogin || prefs.read(K.historyPause)) {
      enableHeart = false;
    }

    if (PlatformUtils.isAndroid) {
      if (autoPiP) {
        if (DeviceUtils.sdkInt < 31) {
          PiliAndroidHelper.setUserLeaveHint(_onUserLeaveHint);
        } else {
          _isAutoEnterPip = true;
        }
      }
    } else if (PlatformUtils.isIOS && autoPiP && IOSPipHelper.isAvailable) {
      _isAutoEnterPip = true;
    }
  }

  void _onUserLeaveHint() {
    if (hasMiniPlayer) {
      enterPip();
      return;
    }
    if (playerStatus.isPlaying && _isCurrVideoPage) {
      enterPip();
    }
  }

  // 获取实例 传参
  static PlPlayerController getInstance({bool isLive = false}) {
    // 如果实例尚未创建，则创建一个新实例
    return (_instance ??= PlPlayerController._())
      ..isLive = isLive
      .._isCloseAll = false
      .._playerCount += 1;
  }

  static bool _isAnimPgcType(int? pgcType) => pgcType == 1 || pgcType == 4;

  void resetTempSettings({int? nextPgcType}) {
    if (!tempPlayerConf) {
      return;
    }

    if (kDebugMode) {
      debugPrint(
        '[PlPlayer] resetTempSettings (currentContext: $_activeVideoContextKey, nextPgcType: $nextPgcType)',
      );
    }

    enableShowDanmaku.value = prefs.read(K.enableShowDanmaku);
    enableShowLiveDanmaku.value = prefs.read(K.enableShowLiveDanmaku);
    mediaSystem?.controls.enableBackgroundPlay = prefs.read(
      K.enableBackgroundPlay,
    );
    continuePlayInBackground.value = prefs.read(K.continuePlayInBackground);
    playRepeat = prefs.read(K.playRepeat);
    cacheVideoQa = PlatformUtils.isMobile ? null : prefs.defaultVideoQa;
    cacheAudioQa = prefs.defaultAudioQa;
    if (_playbackSpeed.value != playSpeedDefault) {
      unawaited(setPlaybackSpeed(playSpeedDefault));
    }

    final defaultSuperResolutionType = _isAnimPgcType(nextPgcType)
        ? prefs.superResolutionType
        : SuperResolutionType.disable;
    superResolutionType.value = defaultSuperResolutionType;
    if (_videoPlayerController != null) {
      unawaited(setShader(defaultSuperResolutionType, _videoPlayerController!));
    }

    resetAllVideoPictureParameters(persist: false);
  }

  int _normalizeVideoPictureParameter(num value) => value
      .round()
      .clamp(videoPictureParameterMin, videoPictureParameterMax)
      .toInt();

  Signal<int>? _videoPictureParameterState(String property) =>
      switch (property) {
        'brightness' => videoBrightness,
        'contrast' => videoContrast,
        'saturation' => videoSaturation,
        'gamma' => videoGamma,
        'hue' => videoHue,
        _ => null,
      };

  void setVideoPictureParameter(String property, num value) {
    final state = _videoPictureParameterState(property);
    if (state == null) return;

    final normalized = _normalizeVideoPictureParameter(value);
    state.value = normalized;
    _applyVideoPictureProperty(property, normalized);
    _scheduleVideoPictureSettingsSave();
  }

  void resetVideoPictureParameter(String property) {
    setVideoPictureParameter(property, 0);
  }

  void setAudioDelay(int value) {
    audioDelayMs.value = value.clamp(audioDelayMin, audioDelayMax).toInt();
    _applyAudioDelay();
    _scheduleVideoPictureSettingsSave();
  }

  void resetAudioDelay() => setAudioDelay(0);

  void _applyAudioDelay() {
    final player = _videoPlayerController;
    if (player == null || onlyPlayAudio.value) return;
    try {
      player.setProperty('audio-delay', (audioDelayMs.value / 1000).toString());
    } catch (_) {}
  }

  void resetAllVideoPictureParameters({bool persist = true}) {
    videoBrightness.value = 0;
    videoContrast.value = 0;
    videoSaturation.value = 0;
    videoGamma.value = 0;
    videoHue.value = 0;
    audioDelayMs.value = 0;
    applyVideoPictureParameters();
    if (persist) {
      _scheduleVideoPictureSettingsSave();
    }
  }

  void _applyVideoPictureProperty(String property, int value) {
    final player = _videoPlayerController;
    if (player == null || onlyPlayAudio.value) return;
    try {
      player.setProperty(property, value.toString());
    } catch (_) {}
  }

  void applyVideoPictureParameters([Player? target]) {
    final player = target ?? _videoPlayerController;
    if (player == null || onlyPlayAudio.value) return;
    try {
      player
        ..setProperty('brightness', videoBrightness.value.toString())
        ..setProperty('contrast', videoContrast.value.toString())
        ..setProperty('saturation', videoSaturation.value.toString())
        ..setProperty('gamma', videoGamma.value.toString())
        ..setProperty('hue', videoHue.value.toString())
        ..setProperty('audio-delay', (audioDelayMs.value / 1000).toString());
    } catch (_) {}
  }

  void _scheduleVideoPictureSettingsSave() {
    if (tempPlayerConf) return;
    _videoPictureSaveTimer?.cancel();
    _videoPictureSaveTimer = Timer(
      _videoPictureSaveDelay,
      persistVideoPictureSettings,
    );
  }

  void persistVideoPictureSettings() {
    _videoPictureSaveTimer?.cancel();
    _videoPictureSaveTimer = null;
    if (tempPlayerConf) return;
    prefs.writeChanged([
      K.videoBrightness.to(videoBrightness.value),
      K.videoContrast.to(videoContrast.value),
      K.videoSaturation.to(videoSaturation.value),
      K.videoGamma.to(videoGamma.value),
      K.videoHue.to(videoHue.value),
      K.audioDelayMs.to(audioDelayMs.value),
    ]);
  }

  static const Duration _loudnessSaveDelay = Duration(milliseconds: 250);
  late final Signal<String> audioNormalizationMode = signal(
    prefs.audioNormalization,
  );
  late final Signal<int> loudnessTarget = signal(prefs.loudnessTarget);
  late final Signal<int> loudnessStrength = signal(prefs.loudnessStrength);
  late final Signal<bool> showPlayerLoudnessBtn = signal(
    prefs.showPlayerLoudnessBtn,
  );
  final Signal<Volume?> currentVolume = Signal<Volume?>(null);
  Timer? _loudnessSaveTimer;

  bool get enableAudioNormalization =>
      AudioNormalization.isEnabledConfig(audioNormalizationMode.value);

  LoudnessActiveSummary get loudnessActiveSummary =>
      AudioNormalization.describeActiveState(
        config: audioNormalizationMode.value,
        targetLufs: loudnessTarget.value,
        strength: loudnessStrength.value,
        volume: currentVolume.value,
        fallbackConfig: prefs.fallbackNormalization,
        isLive: isLive,
      );

  /// 实时下发 mpv 音频滤镜（支持普通播放、后台播放、听视频、后台自动纯音频、画中画、缓存视频与直播）
  void applyAudioNormalization([Player? target]) {
    final player = target ?? _videoPlayerController;
    if (player == null) return;
    applyCombinedAudioFilters(
      player,
      config: audioNormalizationMode.value,
      targetLufs: loudnessTarget.value,
      strength: loudnessStrength.value,
      volume: currentVolume.value,
      fallbackConfig: prefs.fallbackNormalization,
      isLive: isLive,
    );
  }

  void toggleLoudnessBalance([bool? enable]) {
    final nextEnabled = enable ?? !enableAudioNormalization;
    if (nextEnabled) {
      final mode = prefs.lastEnabledAudioNormalization;
      audioNormalizationMode.value = mode;
      prefs.writeChanged([
        K.audioNormalization.to(mode),
        K.lastEnabledAudioNormalization.to(mode),
      ]);
    } else {
      if (enableAudioNormalization) {
        prefs.write(
          K.lastEnabledAudioNormalization.to(audioNormalizationMode.value),
        );
      }
      audioNormalizationMode.value = AudioNormalization.disableCode;
      prefs.write(K.audioNormalization.to(AudioNormalization.disableCode));
    }
    applyAudioNormalization();
  }

  void setAudioNormalizationMode(String mode) {
    final normalized = mode.trim().isEmpty
        ? AudioNormalization.disableCode
        : mode.trim();
    audioNormalizationMode.value = normalized;
    prefs.writeChanged([
      K.audioNormalization.to(normalized),
      if (AudioNormalization.isEnabledConfig(normalized))
        K.lastEnabledAudioNormalization.to(normalized),
    ]);
    applyAudioNormalization();
  }

  void setLoudnessTarget(num value, {bool persist = true}) {
    final clamped = value
        .round()
        .clamp(
          AudioNormalization.minTargetLufs,
          AudioNormalization.maxTargetLufs,
        )
        .toInt();
    loudnessTarget.value = clamped;
    if (!enableAudioNormalization) {
      audioNormalizationMode.value = AudioNormalization.bewlyCode;
      prefs.writeChanged([
        K.audioNormalization.to(AudioNormalization.bewlyCode),
        K.lastEnabledAudioNormalization.to(AudioNormalization.bewlyCode),
      ]);
    }
    applyAudioNormalization();
    if (persist) {
      _scheduleLoudnessSettingsSave();
    }
  }

  void setLoudnessStrength(num value, {bool persist = true}) {
    final clamped = value
        .round()
        .clamp(AudioNormalization.minStrength, AudioNormalization.maxStrength)
        .toInt();
    loudnessStrength.value = clamped;
    if (!enableAudioNormalization) {
      audioNormalizationMode.value = AudioNormalization.bewlyCode;
      prefs.writeChanged([
        K.audioNormalization.to(AudioNormalization.bewlyCode),
        K.lastEnabledAudioNormalization.to(AudioNormalization.bewlyCode),
      ]);
    }
    applyAudioNormalization();
    if (persist) {
      _scheduleLoudnessSettingsSave();
    }
  }

  void resetLoudnessTarget() =>
      setLoudnessTarget(AudioNormalization.defaultTargetLufs);

  void resetLoudnessStrength() =>
      setLoudnessStrength(AudioNormalization.defaultStrength);

  void resetLoudnessSettings() {
    audioNormalizationMode.value = AudioNormalization.bewlyCode;
    loudnessTarget.value = AudioNormalization.defaultTargetLufs;
    loudnessStrength.value = AudioNormalization.defaultStrength;
    showPlayerLoudnessBtn.value = true;
    persistLoudnessSettings();
    applyAudioNormalization();
  }

  void setShowPlayerLoudnessBtn(bool show) {
    showPlayerLoudnessBtn.value = show;
    prefs.write(K.showPlayerLoudnessBtn.to(show));
  }

  void syncAudioNormalizationFromPref() {
    audioNormalizationMode.value = prefs.audioNormalization;
    loudnessTarget.value = prefs.loudnessTarget;
    loudnessStrength.value = prefs.loudnessStrength;
    showPlayerLoudnessBtn.value = prefs.showPlayerLoudnessBtn;
    applyAudioNormalization();
  }

  void _scheduleLoudnessSettingsSave() {
    _loudnessSaveTimer?.cancel();
    _loudnessSaveTimer = Timer(_loudnessSaveDelay, persistLoudnessSettings);
  }

  void persistLoudnessSettings() {
    _loudnessSaveTimer?.cancel();
    _loudnessSaveTimer = null;
    prefs.writeChanged([
      K.audioNormalization.to(audioNormalizationMode.value),
      if (enableAudioNormalization)
        K.lastEnabledAudioNormalization.to(audioNormalizationMode.value),
      K.loudnessTarget.to(loudnessTarget.value),
      K.loudnessStrength.to(loudnessStrength.value),
      K.showPlayerLoudnessBtn.to(showPlayerLoudnessBtn.value),
    ]);
  }

  bool get processing => _session.processing;

  // offline
  bool get isFileSource => dataSource is FileSource;

  // 初始化资源
  Future<bool> setDataSource(
    DataSource dataSource, {
    bool isLive = false,
    bool autoplay = true,
    // 初始化播放位置
    Duration? seekTo,
    PlaybackResume? playbackResume,
    // 初始化播放速度
    double speed = 1.0,
    int? width,
    int? height,
    Duration? duration,
    // 方向
    bool? isVertical,
    // 记录历史记录
    int? aid,
    String? bvid,
    int? cid,
    int? roomId,
    int? epid,
    int? seasonId,
    int? pgcType,
    VideoType? videoType,
    VoidCallback? onInit,
    Volume? volume,
    bool autoFullScreenFlag = false,
    int? rotate,
  }) async {
    if (_playerCount == 0) return false;
    final nextVideoType = videoType ?? VideoType.ugc;
    _progress.bind(
      cid == null
          ? null
          : ProgressVideo(
              cid: cid,
              aid: aid,
              bvid: bvid,
              episode: epid,
              season: seasonId,
              subtype: pgcType,
              type: nextVideoType,
            ),
      resume: playbackResume,
    );
    _recovery.reset();
    try {
      final result = await _session.open(
        autoplay: autoplay,
        prepare: (load) async {
          // 换视频/换P：结束长按及倍速锁定，恢复长按前速度。
          // 必须先于临时配置重置执行，否则 lastPlaybackSpeed 会被先行覆盖
          await releaseSpeedLock();
          if (!load.current) return;
          final nextVideoContextKey = identifyVideo(
            videoType: nextVideoType,
            bvid: bvid,
            cid: cid,
            epId: epid,
            seasonId: seasonId,
          );
          final shouldResetTempSettings =
              tempPlayerConf &&
              _activeVideoContextKey != null &&
              nextVideoContextKey != null &&
              nextVideoContextKey != _activeVideoContextKey;
          // 非 UGC/live 先回全局基准，再 resetTempSettings，避免 temp 重置时仍用作者 playSpeedDefault
          // UGC 的 mid 注入由 intro / playerInit 的 applyAuthorDefaultSpeed 负责
          if (isLive || nextVideoType != VideoType.ugc) {
            resetAuthorDefaultSpeedToGlobal(force: false);
          }
          if (shouldResetTempSettings) {
            resetTempSettings(nextPgcType: pgcType);
          }
          _activeVideoContextKey = nextVideoContextKey;

          // 换源时取消自动只听定时器；点播内部换源保留音频状态。
          _cancelAutoAudioOnlyTimer();
          final wasRestoring = _autoAudioRestoreInProgress;
          _interruptAutoAudioRestore();
          if (wasRestoring &&
              _autoAudioState == AutoAudioOnlyState.autoAudioOnly &&
              !onlyPlayAudio.value) {
            _completeAutoAudioRestore();
          }
          // getInstance 会提前改写 isLive，旧 roomId 才能识别直播到点播的换源。
          if (this.roomId != null && !isLive) {
            onlyPlayAudio.value = false;
            _autoAudioState = AutoAudioOnlyState.idle;
            _audioReopened = false;
          } else if (_autoAudioState == AutoAudioOnlyState.autoAudioOnly) {
            _audioReopened = true;
          }
          this.isLive = isLive;
          this.width = width;
          this.height = height;
          this.dataSource = dataSource;
          _startupTimer = null;
          _endBuffering(Outcome.cancelled);
          _lastDiagnosticError = null;
          _lastBackupMedia = null;
          _backupSourceIndex = 0;
          // 初始化全屏方向
          _isVertical = isVertical ?? false;
          this.roomId = roomId;

          if (showSeekPreview) {
            seekPreview.clear();
          }
          hideDesktopProgressPreview();
          cancelLongPressTimer();
          if (_videoPlayerController != null &&
              _videoPlayerController!.state.playing) {
            await _pauseDecoder(() => load.current);
          }
          if (!load.current) return;
          await _createVideoController(
            dataSource,
            seekTo,
            volume,
            rotate,
            load,
          );
          if (!load.current) return;

          updateDuration(duration ?? _videoPlayerController!.state.duration);
          position.value = buffered.value = seekTo?.inSeconds ?? 0;
          await _initializePlayer(load);
        },
      );
      if (result == null || !result.current) return false;
      if (_canUseSeekPreview) {
        seekPreview.prepare((bvid: this.bvid, cid: this.cid!));
      }
      if (autoFullScreenFlag && autoEnterFullScreen) {
        triggerFullScreen(status: true);
      }
      if (!result.current) return false;
      onInit?.call();
      if (!result.current) return false;
      if (result.autoplay && identical(_instance, this)) await playIfExists();
      if (result.current) await _updatePlaybackResume();
      return result.current;
    } catch (err, stackTrace) {
      if (kDebugMode) {
        debugPrint(stackTrace.toString());
        debugPrint('plPlayer err:  $err');
      }
      return false;
    }
  }

  String? shadersDirPath;
  Future<String> get copyShadersToExternalDirectory async {
    if (shadersDirPath != null) {
      return shadersDirPath!;
    }

    return shadersDirPath = await AssetUtils.getOrCopy(
      'assets/shaders',
      Assets.mpvAnime4KShaders.followedBy(Assets.mpvAnime4KShadersLite),
      path.join(appSupportDirPath, 'anime_shaders'),
    );
  }

  bool get isAnim => _isAnimPgcType(_progress.target?.subtype);
  late final Signal<SuperResolutionType> superResolutionType = signal(
    (isAnim ? prefs.superResolutionType : SuperResolutionType.disable),
  );
  Future<void> setShader([SuperResolutionType? type, NativePlayer? pp]) async {
    if (type == null) {
      type = superResolutionType.value;
    } else {
      superResolutionType.value = type;
      if (isAnim && !tempPlayerConf) {
        prefs.write(K.superResolutionType.select(type));
      }
    }
    pp ??= _videoPlayerController!;
    switch (type) {
      case SuperResolutionType.disable:
        return pp.command(const ['change-list', 'glsl-shaders', 'clr', '']);
      case SuperResolutionType.efficiency:
        return pp.command([
          'change-list',
          'glsl-shaders',
          'set',
          PathUtils.buildShadersAbsolutePath(
            await copyShadersToExternalDirectory,
            Assets.mpvAnime4KShadersLite,
          ),
        ]);
      case SuperResolutionType.quality:
        return pp.command([
          'change-list',
          'glsl-shaders',
          'set',
          PathUtils.buildShadersAbsolutePath(
            await copyShadersToExternalDirectory,
            Assets.mpvAnime4KShaders,
          ),
        ]);
    }
  }

  Future<Player?> _initPlayer() async {
    assert(_videoPlayerController == null);
    if (PlatformUtils.isMobile && prefs.read(K.enableAppVolume)) {
      _volume.synchronize(
        prefs.read(K.appVolume).clamp(0.0, maxVolume).toDouble(),
      );
      volumeBoostUnlocked =
          prefs.read(K.enableVolumeBoost) && volume.peek() > 1.0;
    }
    final player = await Player.create(
      configuration: videoPlayerConfiguration(
        videoSync: prefs.read(K.videoSync),
        autosync: prefs.autosync,
        androidAudioOutput: PlatformUtils.isAndroid ? prefs.audioOutput : null,
      ),
    );

    // >100% 的音量走 af 增益+限幅，避免直接放大 mpv volume 导致削波
    var attached = false;
    try {
      if (_playerCount == 0) return null;
      await setVolumeCapped(
        player,
        PlatformUtils.isMobile && !prefs.read(K.enableAppVolume)
            ? prefs.playerVolume / 100
            : volume.value,
        reapplyFilters: () => applyAudioNormalization(player),
      );

      if (_playerCount == 0) return null;
      assert(_videoController == null);
      final output = await attachVideoOutput(player, decoder: hwdec);

      player.setMediaHeader(
        userAgent: BrowserUa.pc,
        referer: HttpString.baseUrl,
      );

      if (_playerCount == 0) return null;
      _videoController = output;
      _videoPlayerController = player;
      _startListeners(player);
      attached = true;
      return player;
    } finally {
      if (!attached) {
        if (identical(_videoPlayerController, player)) {
          _removeListeners();
          _videoPlayerController = null;
          _videoController = null;
        }
        await player.dispose();
      }
    }
  }

  late final buffer = prefs.initBuffer(_playbackSpeed.value);
  late final liveBuffer = prefs.initLiveBuffer();

  // 配置播放器
  Future<void> _createVideoController(
    DataSource dataSource,
    Duration? seekTo,
    Volume? volume,
    int? rotate,
    SourceLoad load,
  ) async {
    currentVolume.value = volume;
    isBuffering.value = false;
    position.value = seekTo?.inSeconds ?? 0;
    buffered.value = 0;
    danmakuClock.reset(seekTo ?? Duration.zero);
    danmakuController?.clear();

    var player = _videoPlayerController;

    if (player == null) {
      player = await _initPlayer();
      if (player == null || !load.current) return;
      if (isAnim && superResolutionType.value != .disable) {
        await setShader();
      }
    }
    if (!load.current) return;

    assert(!isLive || seekTo == null);
    final media = playbackMedia(
      dataSource.tracks,
      audioOnly: onlyPlayAudio.value,
      start: _playbackResume.pendingTarget ?? seekTo,
      options: {
        if (dataSource is FileSource)
          'cache': 'no'
        else if (isLive)
          ...liveBuffer
        else
          ...buffer,
        'vid': onlyPlayAudio.value ? 'no' : 'auto',
        'video-rotate': ?rotate?.toString(),
      },
    );
    if (dataSource is NetworkSource && dataSource.backups.isNotEmpty) {
      _lastBackupMedia = media;
    }
    final openTimer = dataSource is NetworkSource && !isLive
        ? (Stopwatch()..start())
        : null;
    if (openTimer != null && dataSource is NetworkSource) {
      _diagnosticStartPosition = seekTo ?? Duration.zero;
      _startupTimer = Stopwatch();
      final upos =
          prefs.read(K.bangumiRoamingEnabled) &&
              (_videoType != VideoType.ugc || prefs.read(K.bangumiUposForAll))
          ? prefs.bangumiUpos
          : null;
      final node =
          upos ?? (prefs.customCdnHost == null ? prefs.cdnService : null);
      playbackDiagnostics.record(
        .open,
        video: _videoType,
        cdn: node,
        count: dataSource.backups.length,
      );
    }
    try {
      await _openMedia(player, media, play: false);
      if (!load.current) return;
      if (!isLive) danmakuClock.refresh(positionInMilliseconds);
      if (openTimer != null && identical(this.dataSource, dataSource)) {
        playbackDiagnostics.record(.opened, ms: openTimer.elapsedMilliseconds);
      }
    } catch (_) {
      if (!load.current) return;
      if (openTimer != null && identical(this.dataSource, dataSource)) {
        playbackDiagnostics.record(.openFailed);
      }
      rethrow;
    }
    applyVideoPictureParameters(player);
    applyAudioNormalization(player);
  }

  Future<void> refreshPlayer() => _reopenNetwork(manual: true);

  Future<void> _reopenNetwork({
    bool manual = false,
    NetworkSource? failed,
  }) async {
    if (dataStatus.peek() == DataStatus.none || dataSource is FileSource) {
      return;
    }
    final source = dataSource;
    final player = _videoPlayerController;
    if (player == null || (failed != null && !identical(failed, source))) {
      return;
    }
    try {
      final reopened = await _session.reopen((load) async {
        if (!identical(player, _videoPlayerController) ||
            !identical(source, dataSource)) {
          return false;
        }
        final previous = player.current.isNotEmpty
            ? player.current.last
            : _lastBackupMedia;
        if (previous == null) return false;
        final start =
            _playbackResume.pendingTarget ??
            (player.current.isEmpty ? previous.start : player.state.position);
        final Media next;
        if (failed != null) {
          if (_backupSourceIndex >= failed.backups.length) {
            if (_backupSourceIndex == failed.backups.length) {
              _backupSourceIndex++;
              playbackDiagnostics.record(.exhausted);
              SmartDialog.showToast(
                tr('plugin.pl_player.controller.showtoast_412e14c3'),
              );
            }
            return false;
          }
          final fallback = failed.backups[_backupSourceIndex++];
          _lastDiagnosticError = null;
          _startupTimer?.start();
          playbackDiagnostics.record(
            .backup,
            index: _backupSourceIndex,
            count: failed.backups.length,
          );
          next = playbackMedia(
            fallback,
            start: start,
            audioOnly: onlyPlayAudio.value,
            options: previous.extras,
          );
          _lastBackupMedia = next;
        } else {
          next = isLive ? previous : previous.copyWith(start: start);
          if (!manual && !isLive) {
            final (message, displayTime) = VideoUtils.openFailureHint();
            SmartDialog.showToast(message, displayTime: displayTime);
            playbackDiagnostics.record(.retry);
          }
        }
        await _openMedia(player, next, play: load.autoplay);
        return load.current;
      }, manual: manual);
      if (reopened) await _updatePlaybackResume();
    } catch (_) {
      if (!identical(dataSource, source)) return;
      playbackDiagnostics.record(failed == null ? .retryFailed : .backupFailed);
      if (failed != null) {
        SmartDialog.showToast(
          tr('plugin.pl_player.controller.showtoast_d1c837ed'),
        );
      }
    }
  }

  // 开始播放
  Future<void> _initializePlayer(SourceLoad load) async {
    if (_instance == null) return;
    // 设置倍速
    if (_videoPlayerController != null) {
      final speed = isLive ? 1.0 : playbackSpeed;
      if (_videoPlayerController!.state.rate != speed) {
        await setPlaybackSpeed(speed);
      }
    }
    if (load.current) _initVideoFit();
  }

  List<StreamSubscription<Object?>>? _subscriptions;
  final _positionListeners = ValueListeners<Duration>();
  final _statusListeners = ValueListeners<PlayerStatus>();

  Timer? _wakeLockTimer;

  void _startWakeLockTimer() {
    _wakeLockTimer?.cancel();
    _wakeLockTimer = Timer(const Duration(milliseconds: 500), _stopWakeLock);
  }

  void _stopWakeLockTimer() {
    _wakeLockTimer?.cancel();
    _wakeLockTimer = null;
  }

  void _stopWakeLock() {
    WakelockPlus.disable();
    _updatePlaybackState();
  }

  void _updatePlaybackState({Duration? position}) {
    final player = _videoPlayerController;
    if (player == null) return;
    mediaSystem?.controls.update(
      playOwner,
      playerStatus,
      isBuffering.value,
      isLive,
      position: position ?? player.state.position,
      speed: playbackSpeed,
    );
    _updateIOSPip(position);
  }

  /// 播放事件监听
  void _startListeners(NativePlayer player) {
    void samplePosition(Duration position) {
      final state = player.state;
      if (!identical(player, _videoPlayerController) ||
          state.position != position ||
          position.isNegative) {
        return;
      }
      // Both backends emit a zero during stop/open. A paused source at zero
      // is only seekable once its own timeline or decoder output is known.
      if (position == Duration.zero &&
          state.duration <= Duration.zero &&
          !player.hasOutput) {
        _reportedPosition = null;
        return;
      }
      _reportedPosition = position;
      unawaited(_updatePlaybackResume());
    }

    void outputReady() {
      if (_reportedPosition == null && player.hasOutput) {
        samplePosition(player.state.position);
      }
    }

    assert(_subscriptions == null);
    final stream = player.stream;
    _subscriptions = [
      /// playing
      stream.playing.listen((bool playing) {
        if (playing) {
          playerStatus = .playing;
          _stopWakeLockTimer();
          _updatePlaybackState();
          WakelockPlus.enable();

          if (_isAutoEnterPip &&
              _autoAudioState != AutoAudioOnlyState.autoAudioOnly) {
            if (_isCurrVideoPage || hasMiniPlayer) {
              enterPip(autoEnter: true);
            } else {
              _disableAutoEnterPip();
            }
          }
        } else {
          playerStatus = .paused;
          _startWakeLockTimer();
          _disableAutoEnterPip();
          _updateIOSPip();
        }

        final seconds = player.state.position.inSeconds;
        if (seconds != 0) {
          _recordProgress(seconds, event: .status);
        }
        // Listeners may synchronously change the source or release the player.
        _statusListeners.emit(playing ? .playing : .paused);
      }),

      ///completed
      stream.completed.listen((bool completed) {
        if (completed && !processing) {
          playerStatus = .completed;
          _startWakeLockTimer();

          _recordProgress(-1, event: .finished);
          _statusListeners.emit(.completed);
        }
      }),

      /// position
      stream.position.listen((Duration position) {
        final timer = _startupTimer;
        if (timer != null &&
            timer.isRunning &&
            player.state.playing &&
            !player.state.buffering &&
            position >
                _diagnosticStartPosition + const Duration(milliseconds: 100)) {
          _startupTimer = null;
          playbackDiagnostics.record(.progress, ms: timer.elapsedMilliseconds);
        }
        final posInSeconds = position.inSeconds;

        samplePosition(position);
        if (posInSeconds != this.position.value) {
          if (posInSeconds == 0 && playerStatus.isPlaying) {
            _updatePlaybackState(position: position);
          }

          this.position.value = posInSeconds;

          _recordProgress(posInSeconds);
        }

        danmakuClock.sample(position);
        _positionListeners.emit(position);
      }),
      stream.size.listen((_) => outputReady()),
      stream.audioParams.listen((_) => outputReady()),
      stream.duration.listen((Duration duration) {
        // Consecutive zero position events can be collapsed by the backend.
        if (_reportedPosition == null &&
            duration > Duration.zero &&
            duration == player.state.duration) {
          samplePosition(player.state.position);
        }
        updateDuration(duration);
        _updateIOSPip();
      }),
      stream.buffer.listen((Duration buffer) {
        buffered.value = buffer.inSeconds;
      }),
      stream.buffering.listen((bool buffering) {
        if (!isLive && dataSource is NetworkSource) {
          final timer = _bufferingTimer;
          if (buffering && timer == null) {
            _bufferingTimer = Stopwatch()..start();
            _bufferingSpan = appPerformance.begin(Operation.buffering);
            playbackDiagnostics.record(.buffering);
          } else if (!buffering && timer != null) {
            _endBuffering(Outcome.success);
            playbackDiagnostics.record(
              .buffered,
              ms: timer.elapsedMilliseconds,
            );
          }
        }
        isBuffering.value = buffering;
        if (!playerStatus.isCompleted) {
          _stopWakeLockTimer();
          _updatePlaybackState();
        }
      }),
      if (kDebugMode)
        stream.log.listen(((PlayerLog log) {
          if (log.level == 'error' || log.level == 'fatal') {
            Utils.reportError(
              '${log.level}: ${log.prefix}: ${log.text}\n${player.state.playlist}',
              null,
            );
          } else {
            debugPrint(log.toString());
          }
        })),
      stream.error.listen((String event) {
        if (dataStatus.peek() == DataStatus.none) return;
        if (dataSource is FileSource &&
            event.startsWith("Failed to open file")) {
          return;
        }
        if (isLive) {
          if (event.startsWith('tcp: ffurl_read returned ') ||
              event.startsWith("Failed to open https://") ||
              event.startsWith("Can not open external file https://")) {
            final roomSource = dataSource;
            _recovery.schedule(.live, () {
              if (isLive && identical(dataSource, roomSource)) {
                unawaited(_reopenNetwork());
              }
            });
          }
          return;
        }
        final failedSource = dataSource;
        final hasBackups =
            failedSource is NetworkSource && failedSource.backups.isNotEmpty;
        final tlsHandshakeEnded = event.startsWith(
          'tls: mbedtls_ssl_handshake returned -0x7280',
        );
        if (failedSource is NetworkSource) {
          final PlaybackNotice category = switch (event) {
            _ when tlsHandshakeEnded => .tlsHandshake,
            _ when event.startsWith('tls:') => .tls,
            _ when event.startsWith('tcp:') => .tcp,
            _ when event.startsWith('Could not open codec') => .codec,
            _
                when event.startsWith('Failed to open') ||
                    event.startsWith('Can not open') =>
              .source,
            _ => .other,
          };
          if (_lastDiagnosticError != category) {
            _lastDiagnosticError = category;
            playbackDiagnostics.record(category);
          }
        }
        if ((hasBackups && tlsHandshakeEnded) ||
            event.startsWith("Failed to open https://") ||
            event.startsWith("Can not open external file https://") ||
            //tcp: ffurl_read returned 0xdfb9b0bb
            //tcp: ffurl_read returned 0xffffff99
            event.startsWith('tcp: ffurl_read returned ')) {
          if (failedSource is NetworkSource && hasBackups) {
            final failedAttempt = _backupSourceIndex;
            _recovery.schedule(.backup, () {
              if (identical(dataSource, failedSource) &&
                  _backupSourceIndex == failedAttempt &&
                  buffered.value == 0 &&
                  (isBuffering.value ||
                      (tlsHandshakeEnded && player.current.isEmpty))) {
                unawaited(_reopenNetwork(failed: failedSource));
              }
            });
            return;
          }
          _recovery.schedule(.retry, () {
            if (identical(dataSource, failedSource) &&
                isBuffering.value &&
                buffered.value == 0) {
              unawaited(_reopenNetwork());
            }
          });
        } else if (event.startsWith('Could not open codec')) {
          SmartDialog.showToast(
            tr('plugin.pl_player.controller.showtoast_d8ad2c95', [event]),
          );
        } else if (!onlyPlayAudio.value) {
          if (event.startsWith("error running") ||
              event.startsWith("Failed to open .") ||
              event.startsWith("Cannot open") ||
              event.startsWith("Can not open")) {
            return;
          }
          if (!kDebugMode) {
            Utils.reportError('$event\n${player.state.playlist}');
          }
          // SmartDialog.showToast('视频加载错误, $event');
        }
      }),
    ];
  }

  /// 移除事件监听
  void _removeListeners() {
    _reportedPosition = null;
    _recovery.reset();
    _subscriptions?.forEach((e) => e.cancel());
    _subscriptions?.clear();
    _subscriptions = null;
  }

  /// 跳转至指定位置
  Future<void> seekTo(Duration position, {bool userInitiated = true}) async {
    if (_playerCount == 0) return;
    if (userInitiated) {
      if (processing ||
          _session.reopening ||
          _reportedPosition == null ||
          _playbackResume.hasUserTarget) {
        _playbackResume.selectByUser(position);
        await _updatePlaybackResume();
        return;
      }
      _playbackResume.cancel();
    } else if (processing ||
        _session.reopening ||
        _playbackResume.hasUserTarget) {
      return;
    }
    await _seekPlayer(position);
  }

  Future<void> _seekPlayer(Duration position) async {
    final player = _videoPlayerController;
    if (player == null || _playerCount == 0) return;
    final active = _session.seek.begin();
    _progress.anchor(position);

    try {
      await danmakuClock.seek(
        position,
        player.seekMedia,
        () => player.state.position.inMilliseconds,
      );
      if (active() && identical(player, _videoPlayerController)) {
        _updateIOSPip(position);
      }
    } catch (e) {
      if (kDebugMode) debugPrint('seek failed: $e');
    }
  }

  Future<void>? _updatePlaybackResume() {
    final resume = _playbackResume;
    if (processing ||
        _session.reopening ||
        _playerCount == 0 ||
        dataStatus.value != DataStatus.loaded ||
        resume.pendingTarget == null) {
      return null;
    }
    // 应用的 loaded 和 open Future 均早于原生就绪，不能用界面的预设位置确认。
    final position = _reportedPosition;
    if (position == null) return null;
    if (resume.takeUserSeek() case final target?) {
      return _seekPlayer(target);
    }
    final userSelected = resume.hasUserTarget;
    if (resume.confirm(position)) {
      _progress.anchor(position);
      if (!userSelected) {
        SmartDialog.showToast(
          tr('plugin.pl_player.controller.showtoast_761d1bcd'),
        );
      }
    }
    return null;
  }

  /// 设置倍速
  Future<void> setPlaybackSpeed(double speed) async {
    lastPlaybackSpeed = playbackSpeed;

    final current = _session.rate.begin();
    final player = _videoPlayerController;
    if (speed != player?.state.rate) {
      await player?.setRate(speed);
    } else if (speed == playbackSpeed) {
      return;
    }
    if (!current() || !identical(player, _videoPlayerController)) return;
    syncDanmakuSpeed(speed);
    _updatePlaybackState();
  }

  void syncDanmakuSpeed(double speed) {
    if (!isLive) _playbackSpeed.value = speed;
    if (danmakuController != null) {
      try {
        danmakuController?.updateOption(
          danmakuController!.option.copyWith(
            duration: DanmakuOptions.danmakuDuration / speed,
            staticDuration: DanmakuOptions.danmakuStaticDuration / speed,
          ),
        );
      } catch (_) {}
    }
    if (!isLive) danmakuClock.refresh(positionInMilliseconds);
  }

  // 当前视频 effective 默认倍速（UGC 可为作者专属，非 UGC/live 回退全局）
  double get playSpeedDefault => prefs.playSpeedForAuthor(_authorMidForSpeed);
  int? _authorMidForSpeed;

  /// 按作者更新当前视频的默认倍速。
  /// [force] 为 true 时立即 setPlaybackSpeed；为 false 时只更新 playSpeedDefault 基准。
  Future<void> applyAuthorDefaultSpeed(int? mid, {bool force = true}) async {
    final next = prefs.playSpeedForAuthor(mid);
    final midChanged = _authorMidForSpeed != mid;
    _authorMidForSpeed = mid;
    if (force && (midChanged || _playbackSpeed.value != next)) {
      await setPlaybackSpeed(next);
    }
  }

  /// 非 UGC / live 时回退到全局默认倍速基准。
  void resetAuthorDefaultSpeedToGlobal({bool force = false}) {
    final hadAuthor = _authorMidForSpeed != null;
    _authorMidForSpeed = null;
    if (force && (hadAuthor || _playbackSpeed.value != playSpeedDefault)) {
      unawaited(setPlaybackSpeed(playSpeedDefault));
    }
  }

  Future<void> setDefaultSpeed() async {
    final current = _session.rate.begin();
    final speed = playSpeedDefault;
    final player = _videoPlayerController;
    await player?.setRate(speed);
    if (current() && identical(player, _videoPlayerController)) {
      _playbackSpeed.value = speed;
    }
  }

  bool _showControlsOnNextPlay = false;

  void markManualEpisodeChange() {
    if (prefs.read(K.showControlsOnManualEpisodeChange)) {
      _showControlsOnNextPlay = true;
    }
  }

  bool _consumeShowControlsOnNextPlay() {
    final showControls = _showControlsOnNextPlay;
    _showControlsOnNextPlay = false;
    return showControls;
  }

  /// 底层播放：申请音频焦点 + 启动播放，不含 UI 副作用
  Future<void> _rawPlay({
    bool repeat = false,
    bool userInitiated = true,
  }) async {
    final current = _session.command(playing: true);
    if (repeat) {
      await seekTo(Duration.zero, userInitiated: userInitiated);
      if (!current()) return;
    }
    final player = _videoPlayerController;
    if (player == null || processing || _playerCount == 0) return;
    final timer = _startupTimer;
    if (timer != null && !timer.isRunning) {
      _diagnosticStartPosition = player.state.position;
      timer.start();
      playbackDiagnostics.record(.play);
    }
    final focus = mediaSystem?.focus.prepare(playOwner, active: true);
    await player.play();
    if (!current() || !identical(player, _videoPlayerController)) return;
    focus?.call();
    playerStatus = PlayerStatus.playing;
  }

  /// 播放视频
  Future<void> play({
    bool repeat = false,
    bool hideControls = true,
    bool userInitiated = false,
  }) async {
    if (_playerCount == 0) return;
    // 播放时自动隐藏控制条
    final showControlsOnNextPlay = _consumeShowControlsOnNextPlay();
    if (showControlsOnNextPlay) {
      controls = true;
    } else if (hideControls) {
      controls = false;
    }
    // repeat为true，将从头播放
    await _rawPlay(repeat: repeat, userInitiated: userInitiated);
  }

  Future<void> pause({bool notify = true, bool isInterrupt = false}) =>
      _pauseDecoder(_session.command(playing: false), isInterrupt: isInterrupt);

  Future<PausePermission?> pauseTemporarily() async {
    if (_playerCount == 0 ||
        !playerStatus.isPlaying ||
        _videoPlayerController == null) {
      return null;
    }
    final current = _session.command(playing: false);
    await _pauseDecoder(current);
    return current;
  }

  Future<void> _pauseDecoder(
    bool Function() current, {
    bool isInterrupt = false,
  }) async {
    final player = _videoPlayerController;
    if (player == null || _playerCount == 0) return;
    final focus = isInterrupt
        ? null
        : mediaSystem?.focus.prepare(playOwner, active: false);
    await player.pause();
    if (!current() || !identical(player, _videoPlayerController)) return;
    playerStatus = .paused;
    focus?.call();
  }

  bool tripling = false;

  /// 隐藏控制条
  void hideTaskControls() {
    _timer?.cancel();
    _timer = Timer(showControlDuration, () {
      if (!isSeeking.value && !tripling && !showDesktopProgressFeedback.value) {
        controls = false;
      }
      _timer = null;
    });
  }

  void onSeekStart(int seekFrom) {
    seekPosition.value = seekFrom;
    isSeeking.value = true;
  }

  void onSeekEnd() {
    if (danmakuClock.previewing) {
      danmakuClock.cancelPreview(positionInMilliseconds);
    }
    hasToasted = false;
    isSeeking.value = false;
    if (PlatformUtils.isDesktop) {
      requireDesktopProgressHoverReenter = _desktopProgressPointerInside;
      hideDesktopProgressPreview();
    } else {
      hidePreviewIfNeeded();
    }
    hideTaskControls();
  }

  void _listenForVolumeKeys() {
    // There is one native subscription for the process. A page may be
    // replaced while the same player continues to run in a floating window.
    unawaited(_showSystemVolume(true));
    FlutterVolumeController.addListener(
      (value) {
        if (_playerCount == 0) return;
        _hardwareVolume = value;
        if (!prefs.read(K.enableAppVolume)) {
          _volume.hardware(
            value,
            show: PlatformUtils.isIOS && !FlutterVolumeController.showSystemUI,
          );
        }
      },
      category: AudioSessionCategory.playback,
    ).onError((Object error) {
      if (kDebugMode) {
        debugPrint('Volume keys unavailable: ${error.runtimeType}');
      }
    });
    _stopVolume = () {
      FlutterVolumeController.removeListener();
      unawaited(_showSystemVolume(true));
    };
  }

  static Future<void> _showSystemVolume(bool show) async {
    if (FlutterVolumeController.showSystemUI == show) return;
    try {
      await FlutterVolumeController.updateShowSystemUI(show);
    } catch (error) {
      if (kDebugMode) {
        debugPrint('Volume display unavailable: ${error.runtimeType}');
      }
    }
  }

  double get maxVolume => kIsWeb
      ? 1.0
      : PlatformUtils.isDesktop
      ? prefs.maxVolume
      : (prefs.read(K.enableAppVolume) && prefs.read(K.enableVolumeBoost)
            ? 2.0
            : 1.0);

  // 音量增强二次确认：是否已解锁突破 100%（松手后重置）
  bool volumeBoostUnlocked = false;

  // 已处于 >100% 增强区间时视为已解锁，避免重进应用后首次拖动被强行拉回 100%
  bool get isVolumeBoostUnlocked => volumeBoostUnlocked || volume.value > 1.0;

  // 手势滑动时的音量上限：未解锁时最大 1.0，解锁后最大 2.0
  double get gestureVolumeMax {
    if (prefs.read(K.enableAppVolume) && prefs.read(K.enableVolumeBoost)) {
      return isVolumeBoostUnlocked ? 2.0 : 1.0;
    }
    return maxVolume;
  }

  // 松手时重置解锁状态
  void onVolumeGestureEnd() {
    if (prefs.read(K.enableAppVolume) && prefs.read(K.enableVolumeBoost)) {
      volumeBoostUnlocked = false;
    }
  }

  Future<void>? _setDecoderVolume(double value) => setVolumeCapped(
    _videoPlayerController,
    value,
    reapplyFilters: applyAudioNormalization,
  );

  Future<void> setVolume(double value, {bool showIndicator = true}) async {
    if (_playerCount == 0) return;
    final app = PlatformUtils.isMobile && prefs.read(K.enableAppVolume);
    final key = PlatformUtils.isDesktop
        ? K.desktopVolume
        : app
        ? K.appVolume
        : null;
    if (!_volume.change(
      value,
      show: showIndicator,
      save: key == null
          ? null
          : () => prefs.write(key.to(value.toPrecision(3))),
    )) {
      return;
    }
    try {
      if (!PlatformUtils.isMobile || app) {
        await _setDecoderVolume(value);
      } else {
        unawaited(_showSystemVolume(false));
        await FlutterVolumeController.setVolume(value);
      }
    } catch (error) {
      if (kDebugMode) debugPrint('Volume change failed: ${error.runtimeType}');
    }
  }

  Future<void> onAppVolumeSettingChanged() async {
    if (!PlatformUtils.isMobile || _playerCount == 0) return;
    final app = prefs.read(K.enableAppVolume);
    final active = _volume.switchMode();
    bool current() => active() && app == prefs.read(K.enableAppVolume);
    final gain = prefs.playerVolume / 100;
    if (app) {
      final level = gain.clamp(0.0, maxVolume).toDouble();
      _volume.level.value = level;
      prefs.write(K.appVolume.to(level.toPrecision(3)));
      volumeBoostUnlocked = prefs.read(K.enableVolumeBoost) && level > 1.0;
      unawaited(_showSystemVolume(true));
      await _setDecoderVolume(level);
    } else {
      final previous = volume.peek();
      volumeBoostUnlocked = false;
      await _setDecoderVolume(gain);
      if (!current()) return;
      final hardware =
          _hardwareVolume ?? await FlutterVolumeController.getVolume() ?? 1.0;
      if (!current()) return;
      final level = (hardware * previous / max(gain, .01))
          .clamp(0.0, 1.0)
          .toDouble();
      await _showSystemVolume(false);
      if (!current()) return;
      _volume.level.value = level;
      await FlutterVolumeController.setVolume(level);
    }
    if (current() && _videoPlayerController != null) {
      SmartDialog.showToast(
        tr(
          app
              ? 'plugin.pl_player.controller.showtoast_cea2b301'
              : 'plugin.pl_player.controller.showtoast_0adcd816',
        ),
      );
    }
  }

  Future<void> handleDuck(bool begin) async {
    if (PlatformUtils.isMobile &&
        prefs.read(K.enableAppVolume) &&
        _volume.duck(begin)) {
      await _setDecoderVolume(volume.peek());
    }
  }

  /// Toggle Change the videofit accordingly
  void toggleVideoFit(VideoFitType value) {
    _prefFit = videoFit.value = value;
    prefs.write(K.cacheVideoFit.to(value.index));
  }

  /// 读取fit
  var _prefFit = VideoFitType.values[prefs.read(K.cacheVideoFit)];
  void _initVideoFit() {
    if (_prefFit == .fill && _isVertical) {
      videoFit.value = .contain;
    } else {
      videoFit.value = _prefFit;
    }
  }

  /// 设置后台播放
  void setBackgroundPlay(bool val) {
    mediaSystem?.controls.enableBackgroundPlay = val;
    if (!tempPlayerConf) {
      prefs.write(K.enableBackgroundPlay.to(val));
    }
  }

  set controls(bool visible) {
    if (!visible && PlatformUtils.isDesktop) {
      hideDesktopProgressPreview();
    }
    showControls.value = visible;
    _timer?.cancel();
    if (visible) {
      hideTaskControls();
    }
  }

  Timer? longPressTimer;
  void cancelLongPressTimer() {
    longPressTimer?.cancel();
    longPressTimer = null;
  }

  /// 设置长按倍速状态 live模式下禁用
  Future<void> setLongPressStatus(bool val, {bool isCancel = false}) async {
    if (isLive) {
      return;
    }
    if (controlsLock.value) {
      return;
    }
    if (longPressStatus.value == val) {
      return;
    }
    if (val) {
      if (playerStatus.isPlaying) {
        _speedLockArmed = false;
        _cancelSpeedLockHintTimer();
        longPressStatus.value = val;
        HapticFeedback.lightImpact();
        if (speedLocked) {
          // 锁定态：速度已固化为锁定值，不得再调速——setPlaybackSpeed 会
          // 覆盖 lastPlaybackSpeed（锁定前速度），动态倍速下还会二次翻倍
          speedLockHint.value = SpeedLockHint.swipeDownToUnlock;
        } else {
          await setPlaybackSpeed(
            enableAutoLongPressSpeed ? playbackSpeed * 2 : longPressSpeed,
          );
          if (longPressStatus.value) {
            speedLockHint.value = prefs.read(K.enableLongPressSpeedLock)
                ? SpeedLockHint.swipeUpToLock
                : SpeedLockHint.none;
          }
        }
      }
    } else {
      // 预备态在松手时提交；系统打断（cancel）一律不提交
      final bool commit =
          _speedLockArmed &&
          !isCancel &&
          (speedLocked || prefs.read(K.enableLongPressSpeedLock));
      _speedLockArmed = false;
      longPressStatus.value = val;
      if (speedLocked) {
        if (commit) {
          speedLocked = false;
          HapticFeedback.mediumImpact();
          await setPlaybackSpeed(lastPlaybackSpeed);
          _showTransientSpeedLockHint(SpeedLockHint.unlockedConfirm);
        } else {
          speedLockHint.value = SpeedLockHint.none;
        }
      } else {
        if (commit) {
          speedLocked = true;
          HapticFeedback.mediumImpact();
          _showTransientSpeedLockHint(SpeedLockHint.lockedConfirm);
        } else {
          speedLockHint.value = SpeedLockHint.none;
          await setPlaybackSpeed(lastPlaybackSpeed);
        }
      }
    }
  }

  // 长按倍速锁定：预备阈值 = 播放器实高 × 比例，clamp 到人体工学区间。
  // 比例由实测锚点反推（横屏半屏 48/231≈0.21、横屏全屏 96/411≈0.23），
  // 下限保小窗/小播放器手感，上限≈2.7cm 为拇指第一指节舒适推程封顶
  static const double _speedLockThresholdRatio = 0.22;
  static const double _speedLockThresholdMin = 48;
  static const double _speedLockThresholdMax = 112;
  static const double _speedLockHysteresis = 10;

  /// 长按中手指移动，dy 为相对长按起点的纵向偏移（上滑为负），
  /// [playerHeight] 为播放器组件实高（决定阈值）。
  /// 越线进入预备态、滑回取消预备，均可反复，提交只发生在松手
  void onLongPressMove(double dy, double playerHeight) {
    if (!longPressStatus.value ||
        (!speedLocked && !prefs.read(K.enableLongPressSpeedLock))) {
      return;
    }
    final double threshold = clampDouble(
      playerHeight * _speedLockThresholdRatio,
      _speedLockThresholdMin,
      _speedLockThresholdMax,
    );
    if (speedLocked) {
      // 下滑预备退出
      if (!_speedLockArmed && dy >= threshold) {
        _speedLockArmed = true;
        HapticFeedback.lightImpact();
        speedLockHint.value = SpeedLockHint.releaseToUnlock;
      } else if (_speedLockArmed && dy <= threshold - _speedLockHysteresis) {
        _speedLockArmed = false;
        HapticFeedback.lightImpact();
        speedLockHint.value = SpeedLockHint.swipeDownToUnlock;
      }
    } else {
      // 上滑预备锁定
      if (!_speedLockArmed && dy <= -threshold) {
        _speedLockArmed = true;
        HapticFeedback.lightImpact();
        speedLockHint.value = SpeedLockHint.releaseToLock;
      } else if (_speedLockArmed && dy >= -(threshold - _speedLockHysteresis)) {
        _speedLockArmed = false;
        HapticFeedback.lightImpact();
        speedLockHint.value = SpeedLockHint.swipeUpToLock;
      }
    }
  }

  /// 手动调速（倍速菜单/快捷键）：锁定态下先解除锁定再应用所选速度
  Future<void> setManualPlaybackSpeed(double speed) async {
    if (speedLocked) {
      await releaseSpeedLock(restoreSpeed: false);
    }
    await setPlaybackSpeed(speed);
  }

  /// 结束长按及倍速锁定；[restoreSpeed] 为 true 时恢复长按前速度
  Future<void> releaseSpeedLock({bool restoreSpeed = true}) async {
    if (!speedLocked && !longPressStatus.value) {
      return;
    }
    longPressStatus.value = false;
    speedLocked = false;
    _speedLockArmed = false;
    _cancelSpeedLockHintTimer();
    speedLockHint.value = SpeedLockHint.none;
    if (restoreSpeed) {
      await setPlaybackSpeed(lastPlaybackSpeed);
    }
  }

  void _showTransientSpeedLockHint(SpeedLockHint hint) {
    speedLockHint.value = hint;
    _speedLockHintTimer?.cancel();
    _speedLockHintTimer = Timer(const Duration(seconds: 2), () {
      if (speedLockHint.value == hint) {
        speedLockHint.value = SpeedLockHint.none;
      }
    });
  }

  void _cancelSpeedLockHintTimer() {
    _speedLockHintTimer?.cancel();
    _speedLockHintTimer = null;
  }

  bool get isCompleted {
    final state = _videoPlayerController?.state;
    if (state == null) return false;
    return state.completed ||
        (durationInMilliseconds > 0 &&
            durationInMilliseconds - state.position.inMilliseconds <= 50);
  }

  void toggleDanmaku({bool showToast = false}) {
    final newVal = !enableShowDanmakuAdaptive.value;
    enableShowDanmakuAdaptive.value = newVal;
    if (!tempPlayerConf) {
      prefs.write(
        (isLive ? K.enableShowLiveDanmaku : K.enableShowDanmaku).to(newVal),
      );
    }
    if (showToast) {
      SmartDialog.showToast(newVal ? tr('sync.dmOn') : tr('sync.dmOff'));
    }
  }

  // 双击播放、暂停
  Future<void> onDoubleTapCenter() async {
    final player = _videoPlayerController;
    if (player == null) return;
    if (!isLive && isCompleted) {
      await _rawPlay(repeat: true);
    } else if (player.state.playing) {
      await pause();
    } else {
      await _rawPlay();
    }
  }

  final Signal<bool> mountSeekBackwardButton = signal(false);
  final Signal<bool> mountSeekForwardButton = signal(false);

  void onDoubleTapSeekBackward() {
    mountSeekBackwardButton.value = true;
  }

  void onDoubleTapSeekForward() {
    mountSeekForwardButton.value = true;
  }

  void onForward(Duration duration) {
    onForwardBackward(videoPlayerController!.state.position + duration);
  }

  void onBackward(Duration duration) {
    onForwardBackward(videoPlayerController!.state.position - duration);
  }

  void multiBackwardStart([_]) {
    isSeeking.value = true;
    seekPosition.value = max(
      0,
      seekPosition.value - doubleTapBackwardInSeconds,
    );
  }

  void multiBackwardEnd() {
    if (isSeeking.value) {
      isSeeking.value = false;
      onForwardBackward(Duration(seconds: seekPosition.value));
    } else {
      onBackward(fastBackwardDuration);
    }
  }

  void onForwardBackward(Duration duration) {
    seekTo(duration.clamp(Duration.zero, videoPlayerController!.state.duration))
        .whenComplete(play);
  }

  void doubleTapFuc(DoubleTapType type) {
    if (!enableQuickDouble) {
      onDoubleTapCenter();
      return;
    }
    switch (type) {
      case DoubleTapType.left:
        // 双击左边区域 👈
        onDoubleTapSeekBackward();
        break;
      case DoubleTapType.center:
        onDoubleTapCenter();
        break;
      case DoubleTapType.right:
        // 双击右边区域 👈
        onDoubleTapSeekForward();
        break;
    }
  }

  /// 关闭控制栏
  void onLockControl(bool val) {
    feedBack();
    controlsLock.value = val;
    if (val) {
      hideDesktopProgressPreview();
    }
    if (!val && showControls.value) {
      showControls.notifyMutation();
    }
    controls = !val;
  }

  double screenRatio = 0.0;
  bool get isManualFS => _presentation.manual;
  late final FullScreenMode mode = prefs.fullScreenMode;
  late final horizontalScreen = prefs.read(K.horizontalScreen);
  late final removeSafeArea = prefs.read(K.removeSafeArea);

  Future<void>? changeOrientation({
    required bool isVertical,
    DeviceOrientation? orientation,
  }) {
    if (orientation == null && (mode == .none || mode == .gravity)) {
      return null;
    }
    if (orientation == null &&
        (mode == .vertical ||
            (mode == .auto && isVertical) ||
            (mode == .ratio && (isVertical || screenRatio < kScreenRatio)))) {
      return portraitUpMode();
    } else {
      // https://github.com/flutter/flutter/issues/73651
      // https://github.com/flutter/flutter/issues/183708
      if (PlatformUtils.isAndroid) {
        if ((orientation ?? _orientation) == .landscapeRight) {
          return landscapeRightMode();
        } else {
          return landscapeLeftMode();
        }
      } else {
        if (orientation == .landscapeLeft) {
          return landscapeLeftMode();
        } else {
          return landscapeRightMode();
        }
      }
    }
  }

  // 全屏
  Future<void> triggerFullScreen({
    bool status = true,
    bool inAppFullScreen = false,
    DeviceOrientation? orientation,
    bool isManualFS = true,
  }) {
    if (isDesktopPip) return Future.value();
    final previous = isFullScreen.peek();
    final result = _presentation.request(
      status,
      manual: isManualFS,
      apply: () async {
        if (!PlatformUtils.isMobile) {
          if (status) {
            enterDesktopFullScreen(inAppFullScreen: inAppFullScreen);
          } else {
            exitDesktopFullScreen();
          }
          return;
        }
        // Both commands must be sent before yielding. On disposal the host
        // can then reset rotation and system bars without a late override.
        final systemBars = status
            ? hideSystemBar()
            : removeSafeArea
            ? null
            : showSystemBar();
        final rotation = status
            ? changeOrientation(
                isVertical: isVertical,
                orientation: orientation,
              )
            : orientation == null && mode == .none
            ? null
            : resetScreenRotation();
        await Future.wait([?systemBars, ?rotation]);
      },
    );
    if (previous != isFullScreen.peek()) {
      updateSubtitleStyle();
    }
    return result;
  }

  void addPositionListener(ValueChanged<Duration> listener) {
    if (_playerCount == 0) return;
    _positionListeners.add(listener);
  }

  void removePositionListener(ValueChanged<Duration> listener) =>
      _positionListeners.remove(listener);

  void addStatusListener(ValueChanged<PlayerStatus> listener) {
    if (_playerCount == 0) return;
    _statusListeners.add(listener);
  }

  void removeStatusListener(ValueChanged<PlayerStatus> listener) =>
      _statusListeners.remove(listener);

  void _recordProgress(
    int seconds, {
    ProgressEvent event = ProgressEvent.position,
  }) {
    if (isLive ||
        !enableHeart ||
        dataStatus.peek() != DataStatus.loaded ||
        playerStatus.isPaused) {
      return;
    }
    unawaited(_progress.tick(seconds, event: event));
  }

  Future<void>? flushProgress() {
    final video = _progress.target;
    if (video == null ||
        isLive ||
        !enableHeart ||
        dataStatus.peek() != DataStatus.loaded) {
      return null;
    }
    return _progress.flush(
      video: video,
      resume: _progress.resume,
      position: Duration(milliseconds: positionInMilliseconds),
      durationMs: playerStatus.isCompleted ? durationInMilliseconds : null,
    );
  }

  Future<void>? savePageProgress({
    required ProgressVideo video,
    required PlaybackResume resume,
    required Duration position,
    int? durationMs,
  }) {
    if (!enableHeart) return null;
    return _progress.flush(
      video: video,
      resume: resume,
      position: position,
      durationMs: durationMs,
    );
  }

  void setPlayRepeat(PlayRepeat type) {
    playRepeat = type;
    if (!tempPlayerConf) prefs.write(K.playRepeat.to(type));
  }

  void putSubtitleSettings() {
    prefs.writeChanged([
      K.subtitleFontScale.to(subtitleFontScale),
      K.subtitleFontScaleFS.to(subtitleFontScaleFS),
      K.subtitlePaddingH.to(subtitlePaddingH),
      K.subtitlePaddingB.to(subtitlePaddingB),
      K.subtitleBgOpacity.to(subtitleBgOpacity),
      K.subtitleStrokeWidth.to(subtitleStrokeWidth),
      K.subtitleFontWeight.to(subtitleFontWeight),
      K.subtitleSecondaryFontScale.to(subtitleSecondaryFontScale),
      K.subtitleSecondaryFontScaleFS.to(subtitleSecondaryFontScaleFS),
      K.subtitleSecondaryBgOpacity.to(subtitleSecondaryBgOpacity),
      K.subtitleSecondaryStrokeWidth.to(subtitleSecondaryStrokeWidth),
      K.subtitleSecondaryFontWeight.to(subtitleSecondaryFontWeight),
      K.subtitleSecondarySpacing.to(subtitleSecondarySpacing),
    ]);
  }

  bool _isCloseAll = false;
  bool get isCloseAll => _isCloseAll;

  Future<void>? resetScreenRotation() {
    if (horizontalScreen) {
      return fullMode();
    } else {
      return portraitUpMode();
    }
  }

  void onCloseAll() {
    if (_isCloseAll) return;
    _isCloseAll = true;
    if (PlatformUtils.isDesktop) exitDesktopFullScreen();
    // 只让顶页执行退场动画，播放器纹理留到最后一个页面卸载时释放。
    nav.videoToHome();
  }

  // ──────────────────────────────────────────────
  // 后台自动只听音频 — 状态机
  // ──────────────────────────────────────────────

  /// 手动听视频/仅播放音频标记，由三点菜单或直播按钮调用
  void markManualOnlyPlayAudio(bool enabled) {
    _interruptAutoAudioRestore();
    if (enabled) {
      _cancelAutoAudioOnlyTimer();
      _autoAudioState = AutoAudioOnlyState.manualAudioOnly;
    } else {
      if (_autoAudioState == AutoAudioOnlyState.manualAudioOnly ||
          _autoAudioState == AutoAudioOnlyState.autoAudioOnly) {
        _autoAudioState = AutoAudioOnlyState.idle;
      }
    }
  }

  /// 设置项变更时调用
  void onAutoAudioOnlySettingChanged() {
    if (!prefs.read(K.autoAudioOnlyInBackground) ||
        !continuePlayInBackground.value) {
      if (_autoAudioState == AutoAudioOnlyState.arm ||
          _autoAudioState == AutoAudioOnlyState.pipHold) {
        _cancelAutoAudioOnlyTimer();
        _autoAudioState = AutoAudioOnlyState.idle;
      } else if (_autoAudioState == AutoAudioOnlyState.autoAudioOnly) {
        _cancelAutoAudioOnlyTimer();
        unawaited(restoreFromAutoAudioOnly());
      }
    }
  }

  void _cancelAutoAudioOnlyTimer() {
    _autoAudioOnlyTimer?.cancel();
    _autoAudioOnlyTimer = null;
  }

  bool _armAutoAudioOnly() {
    if (!_canEnterAutoAudioOnly()) return false;
    _cancelAutoAudioOnlyTimer();
    _autoAudioOnlyTimer = Timer(
      const Duration(seconds: 10),
      applyAutoAudioOnly,
    );
    _autoAudioState = AutoAudioOnlyState.arm;
    return true;
  }

  /// 自动只听准入检查
  bool _canEnterAutoAudioOnly() {
    if (!PlatformUtils.isMobile) return false;
    if (!prefs.read(K.autoAudioOnlyInBackground)) return false;
    if (!continuePlayInBackground.value) return false;
    if (_videoPlayerController == null) return false;
    if (!playerStatus.isPlaying) return false;
    if (isPipMode) return false;
    if (_autoAudioState == AutoAudioOnlyState.manualAudioOnly) return false;
    if (_autoAudioState == AutoAudioOnlyState.autoAudioOnly) return false;
    if (routeStackObserver.currentPage == RouteId.audio) return false;
    // 点播有独立音轨才可切；直播没有音轨限制
    if (!isLive && !_hasIndependentAudioTrack) return false;
    return true;
  }

  bool get _hasIndependentAudioTrack {
    if (dataSource is FileSource) {
      return !(dataSource as FileSource).isMp4;
    }
    return dataSource.audioSource?.isNotEmpty == true;
  }

  /// 后台 10 秒到点，切到只听
  Future<void> applyAutoAudioOnly() async {
    if (!_canEnterAutoAudioOnly()) {
      _autoAudioState = AutoAudioOnlyState.idle;
      return;
    }

    onlyPlayAudio.value = true;

    if (isLive) {
      // 直播：重拉 only_audio=1
      _autoAudioState = AutoAudioOnlyState.autoAudioOnly;
      await onNeedsPlayerInit?.call();
    } else {
      // 点播：vid=no
      try {
        _videoPlayerController?.setProperty('file-local-options/vid', 'no');
      } catch (_) {
        onlyPlayAudio.value = false;
        _autoAudioState = AutoAudioOnlyState.idle;
        return;
      }
      _audioReopened = false;
      _autoAudioState = AutoAudioOnlyState.autoAudioOnly;
    }
  }

  /// 回到前台，恢复画面
  Future<void> restoreFromAutoAudioOnly() async {
    if (_autoAudioState != AutoAudioOnlyState.autoAudioOnly) return;
    if (_autoAudioRestoreInProgress) return;

    _cancelAutoAudioOnlyTimer();
    _autoAudioRestoreInProgress = true;
    final restoreGeneration = ++_autoAudioRestoreGeneration;
    suppressBufferingIndicator.value = !isLive && !_audioReopened;

    try {
      // 直播，以及自动只听期间已经重开过纯音频 Media 的点播，
      // 都没有可供 vid=auto 复用的视频输入，直接走页面级恢复。
      if (isLive || _audioReopened) {
        await _fullRestore();
        return;
      }

      final player = _videoPlayerController;
      if (player == null || player.current.isEmpty) {
        await _fullRestore();
        return;
      }

      onlyPlayAudio.value = false;

      // 第一层：在当前 EDL Media 上重新选择视频轨，不重开 Media。
      try {
        player.setProperty('file-local-options/vid', 'auto');
      } catch (_) {
        await _fullRestore();
        return;
      }
      applyVideoPictureParameters();
      applyAudioNormalization(player);

      final restoredByTrackSwitch = await _waitForVideoOutput(
        restoreGeneration,
        checkCurrentState: false,
      );
      if (!_isAutoAudioRestoreCurrent(restoreGeneration)) {
        return;
      }

      if (restoredByTrackSwitch) {
        _completeAutoAudioRestore();
        return;
      }

      if (!_canUseAutoAudioRestoreFallback(player)) {
        _completeAutoAudioRestore();
        return;
      }

      // 第二层：当前 EDL 仍可复用时，只重开这一个 Media。
      if (await _reopenCurrentMedia(restoreGeneration)) {
        _completeAutoAudioRestore();
        return;
      }

      if (_isAutoAudioRestoreCurrent(restoreGeneration) &&
          _canUseAutoAudioRestoreFallback(player)) {
        // 第三层：当前 Media 也无法恢复时，交给页面重新初始化资源。
        await _fullRestore();
      } else if (_isAutoAudioRestoreCurrent(restoreGeneration)) {
        _completeAutoAudioRestore();
      }
    } finally {
      if (restoreGeneration == _autoAudioRestoreGeneration) {
        _autoAudioRestoreInProgress = false;
        suppressBufferingIndicator.value = false;
      }
    }
  }

  /// 等待当前 Media 恢复真实视频输出。
  Future<bool> _waitForVideoOutput(
    int restoreGeneration, {
    bool checkCurrentState = true,
  }) {
    final player = _videoPlayerController;
    if (player == null) return Future.value(false);
    if (checkCurrentState && _hasVideoOutput(player)) {
      return Future.value(true);
    }

    final completer = _autoAudioRestoreCompleter = Completer<bool>();
    _autoAudioRestoreSubscription = player.stream.videoParams.listen((_) {
      if (!_isAutoAudioRestoreCurrent(restoreGeneration)) {
        _finishAutoAudioRestoreWait(false);
      } else if (_hasVideoOutput(player)) {
        _finishAutoAudioRestoreWait(true);
      }
    });
    _autoAudioRestoreTimer = Timer(
      const Duration(seconds: 4),
      () => _finishAutoAudioRestoreWait(false),
    );
    return completer.future;
  }

  bool _hasVideoOutput(Player player) {
    final state = player.state;
    if (state.track.video.id == 'no') return false;
    final params = state.videoParams;
    final width = params.dw ?? params.w ?? 0;
    final height = params.dh ?? params.h ?? 0;
    return width > 0 && height > 0;
  }

  bool _canUseAutoAudioRestoreFallback(Player player) =>
      playerStatus.isPlaying || player.state.buffering;

  bool _isAutoAudioRestoreCurrent(int restoreGeneration) =>
      restoreGeneration == _autoAudioRestoreGeneration &&
      _autoAudioState == AutoAudioOnlyState.autoAudioOnly &&
      _lastAppLifecycleState != AppLifecycleState.hidden &&
      _lastAppLifecycleState != AppLifecycleState.paused &&
      _lastAppLifecycleState != AppLifecycleState.detached &&
      !isPipMode;

  void _completeAutoAudioRestore() {
    _autoAudioState = AutoAudioOnlyState.idle;
    _audioReopened = false;
  }

  void _finishAutoAudioRestoreWait(bool result) {
    final completer = _autoAudioRestoreCompleter;
    if (completer == null || completer.isCompleted) return;
    _autoAudioRestoreTimer?.cancel();
    _autoAudioRestoreTimer = null;
    unawaited(_autoAudioRestoreSubscription?.cancel());
    _autoAudioRestoreSubscription = null;
    _autoAudioRestoreCompleter = null;
    completer.complete(result);
  }

  void _interruptAutoAudioRestore() {
    if (!_autoAudioRestoreInProgress && _autoAudioRestoreCompleter == null) {
      return;
    }
    _autoAudioRestoreGeneration++;
    _autoAudioRestoreInProgress = false;
    suppressBufferingIndicator.value = false;
    _finishAutoAudioRestoreWait(false);
  }

  void _interruptAutoAudioRestoreForBackground() {
    _interruptAutoAudioRestore();
    if (_autoAudioState != AutoAudioOnlyState.autoAudioOnly) return;
    final player = _videoPlayerController;
    // 进入 PiP 或画面已恢复时，退出自动只听并交给后续生命周期按常规处理。
    if (isPipMode || player == null || _hasVideoOutput(player)) {
      _completeAutoAudioRestore();
      return;
    }
    // 尚未出画便再次退后台：撤回进行中的 vid=auto，避免状态机与播放器脱节。
    onlyPlayAudio.value = true;
    try {
      player.setProperty('file-local-options/vid', 'no');
    } catch (_) {
      onlyPlayAudio.value = false;
      _completeAutoAudioRestore();
    }
  }

  /// 第二层：重开当前 Media，避免立即进入页面级 playerInit 的加载状态。
  Future<bool> _reopenCurrentMedia(int restoreGeneration) async {
    final player = _videoPlayerController;
    if (player == null || player.current.isEmpty) return false;
    if (!_isAutoAudioRestoreCurrent(restoreGeneration)) return false;

    try {
      final reopened = await _session.reopen((load) async {
        if (!_isAutoAudioRestoreCurrent(restoreGeneration) ||
            player.current.isEmpty) {
          return false;
        }
        await _openMedia(
          player,
          player.current.last.copyWith(
            start: _playbackResume.pendingTarget ?? player.state.position,
          ),
          play: load.autoplay && player.state.playing,
        );
        return load.current;
      }, allowPaused: true);
      if (!reopened) return false;
      await _updatePlaybackResume();
      if (!_isAutoAudioRestoreCurrent(restoreGeneration)) {
        if (_autoAudioState == AutoAudioOnlyState.autoAudioOnly &&
            onlyPlayAudio.value) {
          try {
            player.setProperty('file-local-options/vid', 'no');
          } catch (_) {}
        }
        return false;
      }
      applyVideoPictureParameters(player);
      applyAudioNormalization(player);
    } catch (_) {
      return false;
    }

    return _waitForVideoOutput(restoreGeneration);
  }

  /// 第三层：点播 playerInit，直播 queryLiveUrl。
  Future<void> _fullRestore() async {
    suppressBufferingIndicator.value = false;
    onlyPlayAudio.value = false;
    _completeAutoAudioRestore();
    await onNeedsPlayerInit?.call();
  }

  /// 生命周期变化 — 由 view 转发
  void handleAutoAudioOnlyLifecycle(AppLifecycleState state) {
    _lastAppLifecycleState = state;

    switch (state) {
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
        _cancelAutoAudioOnlyTimer();
        if (_autoAudioRestoreInProgress) {
          _interruptAutoAudioRestoreForBackground();
        }
        // 已在只听/手动听视频时，保持状态不退出
        if (_autoAudioState == AutoAudioOnlyState.autoAudioOnly ||
            _autoAudioState == AutoAudioOnlyState.manualAudioOnly) {
          break;
        }
        if (isPipMode) {
          _autoAudioState = AutoAudioOnlyState.pipHold;
        } else {
          _armAutoAudioOnly();
        }
        break;
      case AppLifecycleState.resumed:
        _cancelAutoAudioOnlyTimer();
        if (_autoAudioState == AutoAudioOnlyState.autoAudioOnly) {
          if (!_autoAudioRestoreInProgress) {
            unawaited(restoreFromAutoAudioOnly());
          }
        } else if (_autoAudioState == AutoAudioOnlyState.arm ||
            _autoAudioState == AutoAudioOnlyState.pipHold) {
          _autoAudioState = AutoAudioOnlyState.idle;
        }
        // manualAudioOnly / pipHold / arm / idle：保持状态不重置
        break;
      case AppLifecycleState.inactive:
        // 过渡状态，忽略
        break;
      case AppLifecycleState.detached:
        _cancelAutoAudioOnlyTimer();
        _interruptAutoAudioRestore();
        break;
    }
  }

  /// 系统 PiP 变化时由 onPipChanged 调用
  void handleAutoAudioOnlyPipChanged(bool isInPip) {
    if (isInPip) {
      _cancelAutoAudioOnlyTimer();
      if (_autoAudioRestoreInProgress) {
        _interruptAutoAudioRestore();
        if (_autoAudioState == AutoAudioOnlyState.autoAudioOnly &&
            !onlyPlayAudio.value) {
          _completeAutoAudioRestore();
        }
        if (_autoAudioState == AutoAudioOnlyState.idle) {
          _autoAudioState = AutoAudioOnlyState.pipHold;
        }
      } else if (_autoAudioState == AutoAudioOnlyState.arm) {
        _autoAudioState = AutoAudioOnlyState.pipHold;
      }
    } else {
      // PiP 关闭
      _cancelAutoAudioOnlyTimer();
      if (_lastAppLifecycleState == AppLifecycleState.resumed) {
        if (_autoAudioState == AutoAudioOnlyState.autoAudioOnly) {
          unawaited(restoreFromAutoAudioOnly());
        } else if (_autoAudioState == AutoAudioOnlyState.arm ||
            _autoAudioState == AutoAudioOnlyState.pipHold) {
          _autoAudioState = AutoAudioOnlyState.idle;
        }
        // manualAudioOnly 保持不动
      } else if (_lastAppLifecycleState == AppLifecycleState.detached) {
        if (_autoAudioState == AutoAudioOnlyState.arm ||
            _autoAudioState == AutoAudioOnlyState.pipHold) {
          _autoAudioState = AutoAudioOnlyState.idle;
        }
      } else {
        // 仍在后台：仅当不在只听/手动听时重新 arm
        if (_autoAudioState == AutoAudioOnlyState.autoAudioOnly ||
            _autoAudioState == AutoAudioOnlyState.manualAudioOnly) {
          return;
        }
        if (!_armAutoAudioOnly() &&
            (_autoAudioState == AutoAudioOnlyState.arm ||
                _autoAudioState == AutoAudioOnlyState.pipHold)) {
          _autoAudioState = AutoAudioOnlyState.idle;
        }
      }
    }
  }

  void dispose() {
    // Older pages can release their share after a new session takes over.
    // Only the last release may reset rotation, gestures and audio timers.
    if (_playerCount <= 0) return;
    if (_playerCount > 1) {
      _playerCount--;
      return;
    }
    _cancelAutoAudioOnlyTimer();
    _interruptAutoAudioRestore();
    _autoAudioState = AutoAudioOnlyState.idle;
    _audioReopened = false;
    _lastAppLifecycleState = null;
    _presentation.close();
    if (PlatformUtils.isDesktop) exitDesktopFullScreen();
    resetScreenRotation();
    cancelLongPressTimer();
    _cancelSpeedLockHintTimer();
    speedLocked = false;
    _speedLockArmed = false;
    speedLockHint.value = SpeedLockHint.none;
    _playerCount = 0;
    _session.close();
    _bandwidth?.dispose();
    _bandwidth = null;
    segments.close();
    _endBuffering(Outcome.cancelled);
    if (removeSafeArea || isFullScreen.peek()) {
      showSystemBar();
    }
    danmakuController = null;
    danmakuMaskPath.value = null;
    _stopOrientationListener();
    _stopVolume?.call();
    _stopVolume = null;
    _volume.close();
    _disableAutoEnterPip();
    if (playOwner case final owner?) releaseOwner(owner);
    dmState.clear();
    hideDesktopProgressPreview();
    if (showSeekPreview) {
      seekPreview.clear();
    }
    if (PlatformUtils.isAndroid) {
      PiliAndroidHelper.setUserLeaveHint(null);
    } else if (PlatformUtils.isIOS) {
      IOSPipHelper.dispose();
    }
    _timer?.cancel();
    persistVideoPictureSettings();
    persistLoudnessSettings();
    if (PlatformUtils.isDesktop && isAlwaysOnTop.value) {
      WindowController.instance.window?.isAlwaysOnTop = false;
    }

    _removeListeners();
    danmakuClock.close();
    _positionListeners.clear();
    _statusListeners.clear();
    _stopWakeLockTimer();
    WakelockPlus.disable();
    if (kDebugMode) {
      debugPrint('dispose player');
    }
    _videoPlayerController?.dispose();
    _videoPlayerController = null;
    _videoController = null;
    _activeVideoContextKey = null;
    danmakuMaskPath.dispose();
    if (identical(_instance, this)) _instance = null;
  }

  void setContinuePlayInBackground() {
    continuePlayInBackground.invert();
    if (!tempPlayerConf) {
      prefs.write(
        K.continuePlayInBackground.to(continuePlayInBackground.value),
      );
    }
    // 关掉后台播放时，停止自动只听状态机
    if (!continuePlayInBackground.value) {
      onAutoAudioOnlySettingChanged();
    }
  }

  late final seekPreview = SeekPreview(
    (source) => VideoHttp.videoshot(bvid: source.bvid, cid: source.cid),
  );
  late final showSeekPreview = prefs.read(K.showSeekPreview);
  final Signal<bool> showDesktopProgressFeedback = signal(false);
  final Signal<double?> desktopProgressHoverValue = Signal<double?>(null);
  final Signal<int> progressPreviewSeconds = signal(0);
  bool _desktopProgressPointerInside = false;
  bool requireDesktopProgressHoverReenter = false;

  bool get _canUseSeekPreview =>
      !isFileSource && showSeekPreview && cid != null && _bvid != null;

  double _progressValueFromDuration(Duration value) {
    if (durationInMilliseconds <= 0) {
      return 0.0;
    }
    return (value.inMilliseconds / durationInMilliseconds).clamp(0.0, 1.0);
  }

  void _setDesktopProgressPreviewState(Duration value) {
    final progressValue = _progressValueFromDuration(value);
    progressPreviewSeconds.value = value.inSeconds;
    desktopProgressHoverValue.value = progressValue;
  }

  void updateProgressPreview(Duration value) {
    if (PlatformUtils.isDesktop) {
      _setDesktopProgressPreviewState(value);
      showDesktopProgressFeedback.value = true;
    }
    showPreviewAt(value.inSeconds);
  }

  void onDesktopProgressDragStart(Duration value) {
    _desktopProgressPointerInside = true;
    requireDesktopProgressHoverReenter = false;
    updateProgressPreview(value);
  }

  void onDesktopProgressHoverStart(Duration value) =>
      onDesktopProgressHoverUpdate(value);

  void onDesktopProgressHoverUpdate(Duration value) {
    _desktopProgressPointerInside = true;
    if (controlsLock.value ||
        isSeeking.value ||
        requireDesktopProgressHoverReenter) {
      return;
    }
    updateProgressPreview(value);
  }

  void onDesktopProgressHoverEnd() {
    _desktopProgressPointerInside = false;
    requireDesktopProgressHoverReenter = false;
    if (!isSeeking.value) {
      hideDesktopProgressPreview();
      hideTaskControls();
    }
  }

  void hideDesktopProgressPreview() {
    showDesktopProgressFeedback.value = false;
    desktopProgressHoverValue.value = null;
    hidePreviewIfNeeded();
  }

  void showPreviewAt(int seconds) {
    if (_canUseSeekPreview) {
      seekPreview.show((bvid: bvid, cid: cid!), seconds);
    }
  }

  void hidePreviewIfNeeded() {
    if (showSeekPreview) seekPreview.hide();
  }

  void onPopInvokedWithResult(
    bool didPop, {
    required VoidCallback close,
    bool pauseOnPop = true,
  }) {
    if (didPop) {
      if (pauseOnPop && playerStatus.isPlaying) {
        pause();
      }

      if (PlatformUtils.isAndroid && _playerCount <= 1) {
        _disableAutoEnterPip();
        ScreenBrightnessPlatform.instance.resetApplicationScreenBrightness();
      }

      return;
    }

    if (controlsLock.value) {
      onLockControl(false);
      return;
    }
    if (isDesktopPip) {
      exitDesktopPip();
      return;
    }
    if (isFullScreen.value) {
      triggerFullScreen(status: false);
      return;
    }
    close();
  }
}
