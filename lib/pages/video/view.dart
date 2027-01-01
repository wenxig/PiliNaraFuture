import 'dart:math';

import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:flutter/foundation.dart' show kDebugMode, clampDouble;
import 'package:flutter/services.dart' show SystemChrome;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:screen_brightness_platform_interface/screen_brightness_platform_interface.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/flutter/pop_scope.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/keep_alive_wrapper.dart';
import 'package:pilinarafuture/common/widgets/route_aware_mixin.dart';
import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_behavior.dart'
    show NoOverscrollIndicator;
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView, platformAlwaysClampingPhysics, platformClampingPhysics;
import 'package:pilinarafuture/common/widgets/simple_app_bar.dart';
import 'package:pilinarafuture/common/widgets/sliver/video_header.dart';
import 'package:pilinarafuture/common/widgets/svg/play_icon.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/common/widgets/video_sheet.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/downloads/presentation/scope.dart';
import 'package:pilinarafuture/features/player/presentation/window_transition.dart';
import 'package:pilinarafuture/features/player/presentation/window_video.dart';
import 'package:pilinarafuture/features/video/presentation/header_motion.dart';
import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/features/video/presentation/triple_press.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/episode_panel_type.dart';
import 'package:pilinarafuture/models/common/list_order.dart';
import 'package:pilinarafuture/models/common/pgc_episode_type.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode_base.dart';
import 'package:pilinarafuture/models_new/video/video_tag/data.dart';
import 'package:pilinarafuture/pages/ai_chat/view.dart';
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/pages/danmaku/view.dart';
import 'package:pilinarafuture/pages/episode_panel/view.dart';
import 'package:pilinarafuture/pages/video/ai_conclusion/view.dart';
import 'package:pilinarafuture/pages/video/chat.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/discussion.dart';
import 'package:pilinarafuture/pages/video/first_frame.dart';
import 'package:pilinarafuture/pages/video/introduction/local/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/local/view.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/view.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/widgets/intro_detail.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/widgets/season.dart'
    as pgc;
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/view.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/page.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/season.dart'
    as ugc;
import 'package:pilinarafuture/pages/video/member/controller.dart';
import 'package:pilinarafuture/pages/video/member/view.dart';
import 'package:pilinarafuture/pages/video/related/view.dart';
import 'package:pilinarafuture/pages/video/reply/controller.dart';
import 'package:pilinarafuture/pages/video/reply/view.dart';
import 'package:pilinarafuture/pages/video/send_danmaku/open.dart';
import 'package:pilinarafuture/pages/video/view_point/view.dart';
import 'package:pilinarafuture/pages/video/widgets/header_control.dart';
import 'package:pilinarafuture/pages/video/widgets/intro_layout.dart';
import 'package:pilinarafuture/pages/video/widgets/keyboard_scrollable.dart';
import 'package:pilinarafuture/pages/video/widgets/pane_resizer.dart';
import 'package:pilinarafuture/pages/video/widgets/player_focus.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/playback/metadata.dart';
import 'package:pilinarafuture/playback/mini_player.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_mode.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_repeat.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/fullscreen.dart';
import 'package:pilinarafuture/plugin/pl_player/view/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/live_pip_overlay_service.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/services/pip_overlay_service.dart';
import 'package:pilinarafuture/services/route_stack_observer.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/image_utils.dart';
import 'package:pilinarafuture/utils/max_screen_size.dart';
import 'package:pilinarafuture/utils/mobile_observer.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class VideoDetailPageV extends StatefulWidget {
  const VideoDetailPageV({super.key, required this.args, this.visitId});
  final int? visitId;
  final Map args;

  @override
  State<VideoDetailPageV> createState() => _VideoDetailPageVState();
}

class _VideoDetailPageVState extends State<VideoDetailPageV>
    with
        RouteAware,
        RouteAwareMixin,
        WidgetsBindingObserver,
        TickerProviderStateMixin {
  late final _header = VideoHeaderMotion(
    vsync: this,
    toolbar: kToolbarHeight,
    onFrame: () {
      if (mounted && _isPageOwner) videoDetailController.refreshPage();
    },
    onExpanded: () {
      if (mounted && _isPageOwner) videoDetailController.scrollRatio.value = 0;
    },
  );
  late final EffectCleanup _unwatchOrientation;
  late TabController _tabs;
  bool _reduceMotion = false;

  void _layoutVideo() {
    final size = Size(maxWidth, maxHeight);
    _header.layout(
      normal: size.shortestSide / Style.aspectRatio16x9,
      tall: max(size.longestSide * 0.65, size.shortestSide),
      vertical: videoDetailController.isVertical.peek(),
      reduced: _reduceMotion,
    );
  }

  void _revealVideo(bool vertical) {
    if (!mounted || !_isPageOwner) return;
    final scroll = videoDetailController.scrollCtr;
    final animate =
        isShowing &&
        !isFullScreen &&
        isPortrait &&
        scroll.positions.length == 1;
    _header.reveal(vertical: vertical, offset: animate ? scroll.offset : null);
  }

  TabController _makeTabs(int length) {
    final tabs = AppTabController(
      vsync: this,
      length: length,
      initialIndex: length == 0
          ? 0
          : videoDetailController.selectedTab.clamp(0, length - 1),
      reduceMotion: () => _reduceMotion,
    );
    tabs.addListener(() {
      if (_isPageOwner) videoDetailController.selectedTab = tabs.index;
    });
    return tabs;
  }

  late final VoidCallback _detach;

  late final VideoDetailController videoDetailController;
  late final VideoReplyController _videoReplyController;
  PlPlayerController? plPlayerController;

  bool get _isEnteringPipMode => videoDetailController.isEnteringPip;

  // 标志位：_onPopInvokedWithResult 触发了 didPop=true 但 PiP 被其他视频/直播抢占，
  // 需要在 didPopNext 关闭其他 PiP 后重试启动
  bool _pipRetryPending = false;

  // 标志位：三点菜单「应用内画中画」发起的 pop，一次性；由 _onPopInvokedWithResult 消费，
  // 让本次收起绕过设置开关与嵌套栈判断
  bool _manualPipRequested = false;

  // 归位动画进行中：页面播放器以透明占位先行布局（供量取目标矩形），
  // 恢复握手完成后亮出，期间小窗是唯一可见端
  bool _pipRestoreInFlight = false;
  int _pipRestoreRectAttempts = 0;

  // 页面根节点 key：归位目标矩形以页面根为参照系量取——路由转场期间页面
  // 整体在移动，相对页面根的矩形 == 页面落定后的全局矩形
  final _pageRootKey = GlobalKey();
  final _paneResizerKey = GlobalKey<VideoPaneResizerState>();

  bool get _isPageRatioEnabled =>
      _isPageOwner &&
      isShowing &&
      !isFullScreen &&
      !videoDetailController.plPlayerController.isPipMode;

  bool get _canAdjustPageRatio =>
      _isPageRatioEnabled && (_paneResizerKey.currentState?.canAdjust ?? false);

  void _showPageRatio() {
    if (_canAdjustPageRatio) _paneResizerKey.currentState?.showRatioDialog();
  }

  late final CommonIntroController introController;
  UgcIntroController get ugcIntroController =>
      introController as UgcIntroController;
  PgcIntroController get pgcIntroController =>
      introController as PgcIntroController;
  LocalIntroController get localIntroController =>
      introController as LocalIntroController;

  void _logSponsorBlock(String message) {
    if (!kDebugMode) return;
    logger.i('[${videoDetailController.hashCode}] [SponsorBlock] $message');
  }

  bool get autoExitFullscreen =>
      videoDetailController.plPlayerController.autoExitFullscreen;

  bool get autoPlayEnable =>
      videoDetailController.plPlayerController.autoPlayEnable;

  bool get enableVerticalExpand =>
      videoDetailController.plPlayerController.enableVerticalExpand;

  bool get pipNoDanmaku =>
      videoDetailController.plPlayerController.pipNoDanmaku;

  bool isShowing = true;

  bool get isFullScreen =>
      videoDetailController.plPlayerController.isFullScreen.value;

  // 本页能否被 pop 收起：popScope 的 canPop 与手动小窗入口共用同一判定
  bool get _canPopPage =>
      videoDetailController.canPopPage(isPortrait: isPortrait);

  /// 本页是否持有 controller 级 GlobalKey 的挂载权（见 VideoDetailController.pageOwner）
  bool get _isPageOwner => identical(videoDetailController.pageOwner, this);

  /// 非 owner 页面不挂 controller 级 GlobalKey：同一 controller 被两个驻栈页面
  /// 共用时（同视频复用 / fromPip 展开），离屏旧页每次重建都会把 element 抢回去，
  /// 可见页就只剩黑底；不挂 key 的副本只是一份不可见的普通子树
  GlobalKey<T>? _ownedKey<T extends State<StatefulWidget>>(GlobalKey<T> key) =>
      _isPageOwner ? key : null;

  bool get _shouldShowSeasonPanel {
    if (videoDetailController.isFileSource ||
        isPortrait ||
        !videoDetailController.plPlayerController.horizontalSeasonPanel) {
      return false;
    }
    if (videoDetailController.isUgc) {
      return ugcIntroController.videoDetail.value.hasSeasonOrParts;
    }
    return pgcIntroController.pgcItem.hasEpisodesOrSeasons;
  }

  final videoReplyPanelKey = GlobalKey();
  final videoRelatedKey = GlobalKey();
  final videoIntroKey = GlobalKey();

  /// 播放器键盘焦点：点/悬停视频区、切换 tab 时抢回，方向键恢复音量控制
  final playerFocusNode = FocusNode();

  /// tab 内容区键盘焦点：切到内容 tab 时自动聚焦，方向键免点击滚动内容
  final tabContentFocusNode = FocusNode();

  /// 播放列表 tab 的 EpisodePanel，方向键滚动其当前列表
  // The same side panel can switch between parts and seasons. A panel
  // owns its tab controllers and subscriptions for one source type.
  final _episodeKeys = {
    for (final type in EpisodeType.values) type: GlobalKey<EpisodePanelState>(),
  };

  /// 量取页面播放器矩形。relativeToPage 时以页面根为参照系(用于归位目标,
  /// 规避路由转场偏移),否则为全局坐标(用于收起源矩形,pop/push 甫一触发
  /// 页面尚未移动,全局坐标即所见位置)
  Rect? _playerRect({bool relativeToPage = false}) {
    final renderObject = videoDetailController.videoPlayerKey.currentContext
        ?.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize ||
        // 占位副本挂载初期是零尺寸 SizedBox.shrink,视为未量到,交由重试
        renderObject.size.isEmpty) {
      return null;
    }
    if (relativeToPage) {
      final pageRenderObject = _pageRootKey.currentContext?.findRenderObject();
      if (pageRenderObject is RenderBox && pageRenderObject.attached) {
        return renderObject.localToGlobal(
              Offset.zero,
              ancestor: pageRenderObject,
            ) &
            renderObject.size;
      }
      return null;
    }
    return renderObject.localToGlobal(Offset.zero) & renderObject.size;
  }

  /// C1/C2 共用:页面就绪后量取归位目标矩形并上报协调器。
  /// 播放器占位可能要等 videoState 置位后一两帧才有布局,最多重试 10 帧;
  /// 始终量不到则上报 null(小窗按预估目标降级收尾)
  void _schedulePipRestoreAttach() {
    _pipRestoreRectAttempts = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) => _attachPipRestore());
  }

  void _attachPipRestore() {
    if (!mounted || !_pipRestoreInFlight) return;
    if (!_isPageOwner ||
        !PipOverlayService.isCurrentOwner(videoDetailController)) {
      setState(() => _pipRestoreInFlight = false);
      return;
    }
    final targetRect = _playerRect(relativeToPage: true);
    if (targetRect == null && _pipRestoreRectAttempts++ < 10) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _attachPipRestore());
      return;
    }
    PipOverlayService.transition.attachRestorePage(
      targetRect: targetRect,
      onCompleted: () {
        // 握手完成(或协调器已离开归位相位的防御路径):亮出页面播放器
        if (!mounted) {
          _pipRestoreInFlight = false;
          return;
        }
        setState(() => _pipRestoreInFlight = false);
        // 恢复后控制栏保持收起（一点即出），底部进度/高能条立即可见；
        // 置 true 会让高能条被 offstage 到自动隐藏计时结束
        if (isShowing) {
          plPlayerController?.controls = false;
        }
      },
    );
  }

  @override
  void initState() {
    super.initState();
    final saved = PipOverlayService.matchingSource(widget.args);
    final restoringFromPip = saved is VideoDetailController;
    if (restoringFromPip) {
      videoDetailController = saved;
      _detach = saved.retain();
      widget.args['heroTag'] = saved.heroTag;
      if (PipOverlayService.transition.phase == PipPhase.restoring) {
        _pipRestoreInFlight = true;
        _schedulePipRestoreAttach();
      } else {
        PipOverlayService.stopPip(MiniPlayerExit.restored);
      }
    } else {
      LivePipOverlayService.handoff();
      PipOverlayService.stopPip(MiniPlayerExit.preempted);
      videoDetailController = VideoDetailController(
        widget.args,
        visitId: widget.visitId,
        offline: context.downloads.library,
      )..start();
      _detach = videoDetailController.retain();
    }
    videoDetailController.visitId = widget.visitId;
    if (videoDetailController.removeSafeArea) {
      hideSystemBar();
    }

    if (videoDetailController.showReply) {
      _videoReplyController = videoDetailController.bindDiscussion(
        DetailDiscussion(videoDetailController),
      );
    }

    introController = videoDetailController.bindIntro(() {
      if (videoDetailController.isFileSource) {
        return LocalIntroController(videoDetailController);
      }
      if (videoDetailController.isUgc) {
        return UgcIntroController(videoDetailController);
      }
      return PgcIntroController(videoDetailController);
    });
    _setPlayCallBack();

    videoDetailController.onRequestInAppPip = _enterInAppPipManually;
    // 认领 controller 级 GlobalKey 的挂载权。复用路径下旧页仍驻栈，
    // 其后的重建不再挂这些 key（见 _ownedKey / plPlayer）
    videoDetailController.pageOwner = this;
    _unwatchOrientation = videoDetailController.isVertical.listenChanges(
      _revealVideo,
    );
    _tabs = _makeTabs(videoDetailController.showReply ? 2 : 1);

    if (restoringFromPip) {
      final player = plPlayerController =
          videoDetailController.plPlayerController;
      videoDetailController.bindNeedsPlayerInit();
      introController.startTimer();
      player
        ..addStatusListener(playerListener)
        ..addPositionListener(positionListener);
      if (player.isFullScreen.value) player.triggerFullScreen(status: false);
      player.controls = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_isPageOwner || !isShowing) return;
        videoDetailController.childKey.currentState?.closeBottomSheet();
        videoDetailController.videoState.value = true;
        if (introController case final UgcIntroController intro) {
          intro.updateIndex(force: true);
        }
        if (player.enableSponsorBlock &&
            videoDetailController.segmentList.isNotEmpty) {
          videoDetailController.initSkip();
        }
      });
    } else {
      videoSourceInit();
    }

    addObserverMobile(this);
  }

  // 获取视频资源，初始化播放器
  void videoSourceInit() {
    videoDetailController.queryVideoUrl(autoFullScreenFlag: true);
    if (videoDetailController.autoPlay) {
      plPlayerController = videoDetailController.plPlayerController;
      plPlayerController!
        ..addStatusListener(playerListener)
        ..addPositionListener(positionListener);
    }
  }

  void positionListener(Duration position) {
    final plPlayerController = videoDetailController.plPlayerController;
    if (!plPlayerController.isCurrentVideoSource(
      bvid: videoDetailController.bvid,
      cid: videoDetailController.cid.value,
    )) {
      return;
    }
    videoDetailController.playedTime = position;
    videoDetailController.danmakuMaskController.updatePosition(position);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final isResume = state == .resumed;
    final ctr = videoDetailController.plPlayerController..visible = isResume;
    if (isResume) {
      if (PlatformUtils.isAndroid && !showSystemBar_) {
        SystemChrome.setEnabledSystemUIMode(.immersiveSticky);
      }
      if (!ctr.showDanmaku) {
        introController.startTimer();
        ctr.showDanmaku = true;
      }
    } else if (state == .paused) {
      introController.cancelTimer();
      ctr.showDanmaku = false;
    }
  }

  void _setPlayCallBack() {
    PlPlayerController.setPlayCallBack(
      playCallBack,
      playOwner: introController.mediaOwner,
    );
  }

  Future<void>? playCallBack() {
    if (!isShowing) {
      plPlayerController
        ?..addStatusListener(playerListener)
        ..addPositionListener(positionListener);
    }
    return plPlayerController?.play();
  }

  // 播放器状态监听
  Future<void> playerListener(PlayerStatus status) async {
    final isPlaying = status.isPlaying;
    if (isPlaying) videoDetailController.endScreen.reset();
    if (mounted && _isPageOwner && videoDetailController.scrollCtr.hasClients) {
      if (isPlaying &&
          !_header.pinned &&
          videoDetailController.scrollCtr.positions.length == 1 &&
          videoDetailController.scrollCtr.offset != 0) {
        _revealVideo(videoDetailController.isVertical.peek());
      } else {
        videoDetailController.refreshPage();
      }
    }

    if (status.isCompleted) {
      try {
        if (videoDetailController
                .steinEdgeInfo
                ?.edges
                ?.questions
                ?.firstOrNull
                ?.choices
                ?.isNotEmpty ==
            true) {
          videoDetailController.showSteinEdgeInfo.value = true;
          return;
        }
      } catch (_) {}

      bool exitFlag = true;

      /// 顺序播放 列表循环
      final shuttingDown = playbackTimer.complete(introController.mediaOwner);
      if (!shuttingDown) {
        switch (plPlayerController!.playRepeat) {
          case PlayRepeat.singleCycle:
            exitFlag = false;
            plPlayerController!.play(repeat: true);
          case PlayRepeat.listOrder:
          case PlayRepeat.listCycle:
          case PlayRepeat.autoPlayRelated:
            if (!introController.nextPlay()) {
              if (videoDetailController.isPlayAll &&
                  videoDetailController.canLoadMedia &&
                  videoDetailController.listOrder.isShuffle) {
                exitFlag = false;
                final current = videoDetailController.guardSource();
                final intro = introController;
                videoDetailController.getMediaList().then((_) {
                  if (current() &&
                      !intro.disposed &&
                      intro
                          .videoDetailCtr
                          .plPlayerController
                          .playerStatus
                          .isCompleted) {
                    intro.nextPlay();
                  }
                });
              }
            } else {
              exitFlag = false;
            }
          case PlayRepeat.pause:
        }
      }

      if (exitFlag) {
        if (autoExitFullscreen) {
          plPlayerController!.triggerFullScreen(status: false);
          if (plPlayerController!.controlsLock.value) {
            plPlayerController!.onLockControl(false);
          }
        } else {
          if (plPlayerController!.controlsLock.value &&
              (!PlatformUtils.isAndroid || !PiliAndroidHelper.isPipMode)) {
            plPlayerController!.onLockControl(false);
          }
        }
      }

      final player = plPlayerController!;
      videoDetailController.endScreen.complete(
        fullscreen: player.isFullScreen,
        repeat: player.playRepeat,
        stayedPaused:
            exitFlag &&
            !shuttingDown &&
            !autoExitFullscreen &&
            _isPageOwner &&
            player.usesFullscreenLayout &&
            !player.isDesktopPip &&
            !PipOverlayService.isInPipMode &&
            (!PlatformUtils.isAndroid || !PiliAndroidHelper.isPipMode) &&
            introController is UgcIntroController &&
            videoDetailController.showRelatedVideo,
      );
      if (videoDetailController.endScreen.visible.value) {
        player.controls = false;
      }
    }
  }

  // 继续播放或重新播放
  void continuePlay() {
    plPlayerController!.play();
  }

  /// 未开启自动播放时触发播放
  Future<void>? handlePlay() {
    if (!videoDetailController.isFileSource) {
      if (videoDetailController.isQuerying) {
        if (kDebugMode) debugPrint('handlePlay: querying');
        return null;
      }
      if (videoDetailController.videoUrl == null ||
          videoDetailController.audioUrl == null) {
        if (kDebugMode) {
          debugPrint('handlePlay: videoUrl/audioUrl not initialized');
        }
        videoDetailController.queryVideoUrl();
        return null;
      }
    }
    final plPlayerController = this.plPlayerController =
        videoDetailController.plPlayerController;
    videoDetailController.autoPlay = true;
    plPlayerController
      ..addStatusListener(playerListener)
      ..addPositionListener(positionListener);
    if (plPlayerController.preInitPlayer) {
      if (plPlayerController.autoEnterFullScreen) {
        plPlayerController.triggerFullScreen();
      }
      return plPlayerController.play();
    } else {
      return videoDetailController.playerInit(
        autoplay: true,
        autoFullScreenFlag: true,
      );
    }
  }

  @override
  void dispose() {
    // 仍是 owner 才释放；被下层页面在 didPopNext 收回后这里不能再清
    _unwatchOrientation();
    _header.dispose();
    _tabs.dispose();
    final wasPageOwner = identical(videoDetailController.pageOwner, this);
    if (wasPageOwner) {
      videoDetailController.pageOwner = null;
    }
    if (_pipRestoreInFlight &&
        wasPageOwner &&
        PipOverlayService.isCurrentOwner(videoDetailController)) {
      PipOverlayService.stopPip(MiniPlayerExit.cancelled);
    }
    _pipRestoreInFlight = false;
    if (_pipRetryPending &&
        wasPageOwner &&
        !_isEnteringPipMode &&
        videoDetailController.ownsPlayback) {
      plPlayerController?.pause();
    }

    plPlayerController
      ?..removeStatusListener(playerListener)
      ..removePositionListener(positionListener);

    // 从小窗展开的新页面会复用同一 controller 并重新绑定，只解绑指向本页的引用
    if (videoDetailController.onRequestInAppPip == _enterInAppPipManually) {
      videoDetailController.onRequestInAppPip = null;
    }

    _creatorVideos?.dispose();

    if (wasPageOwner && !_isEnteringPipMode) {
      introController.cancelTimer();
      if (!videoDetailController.plPlayerController.isCloseAll &&
          plPlayerController != null) {
        videoDetailController.saveBeforeLeaving();
      }
    }
    if (!videoDetailController.removeSafeArea) showSystemBar();
    _detach();
    removeObserverMobile(this);

    playerFocusNode.dispose();
    tabContentFocusNode.dispose();
    super.dispose();
  }

  @override
  // 离开当前页面时
  void didPushNext() {
    super.didPushNext();
    _paneResizerKey.currentState?.cancelEditing();
    isShowing = false;

    removeObserverMobile(this);

    if (PlatformUtils.isAndroid) {
      ScreenBrightnessPlatform.instance.resetApplicationScreenBrightness();
    }

    // 2. 计算小窗触发状态
    final playerStatusBeforePush = plPlayerController?.playerStatus;
    final bool willStartPip =
        plPlayerController != null &&
        playerStatusBeforePush?.isPlaying == true &&
        !plPlayerController!.isFullScreen.value &&
        _shouldStartInAppPip();

    // 确定是否需要释放/暂停资源
    final bool shouldKeepAlive = _isEnteringPipMode || willStartPip;

    introController.cancelTimer();

    videoDetailController
      ..playerStatus = willStartPip
          ? PlayerStatus.playing
          : playerStatusBeforePush
      ..brightness = plPlayerController?.brightness.value;

    if (shouldKeepAlive) {
      _logSponsorBlock(
        'didPushNext() preserving blockListener (entering PiP or in PiP mode)',
      );
    } else {
      _logSponsorBlock('didPushNext() cancelling blockListener');
      videoDetailController.cancelBlockListener();
    }

    // 无论是否进入小窗，离开当前页面时都标记隐藏播放器 UI
    // 这样做有两个目的：
    // 1. 收起页面内的播放器副本，小窗展示的是独立副本（不共享 GlobalKey），
    //    避免两份 PLVideoPlayer 同时渲染
    // 2. 确保下次 didPopNext 时 videoState.value = true 能触发 订阅组件 刷新
    videoDetailController.videoState.value = false;

    // 4. 处理播放器实例
    if (plPlayerController != null) {
      videoDetailController.saveWatchProgress();
      plPlayerController!
        ..removeStatusListener(playerListener)
        ..removePositionListener(positionListener);

      if (willStartPip) {
        _startInAppPipIfNeeded();
      } else if (!shouldKeepAlive) {
        // 只有在确定不进入小窗时才暂停播放
        plPlayerController!.pause();
      }
    }
  }

  @override
  // 返回当前页面时
  Future<void> didPopNext() async {
    super.didPopNext();

    // 收回 controller 级 GlobalKey 的挂载权：上层（可能复用同一 controller 的）
    // 视频页正在离开，本页随后的 setState 会重新挂 key 把 element 接回来。
    // 放在 isCloseAll 早返回之前：认领只是改一个字段，任何路径都不该跳过
    videoDetailController.pageOwner = this;
    videoDetailController.onRequestInAppPip = _enterInAppPipManually;
    _layoutVideo();

    if (videoDetailController.plPlayerController.isCloseAll) {
      return;
    }

    // 如果 local 的 plPlayerController 实例指向了已被销毁的单例，刷新它
    if (plPlayerController != videoDetailController.plPlayerController) {
      plPlayerController = videoDetailController.plPlayerController;
    }

    isShowing = true;

    addObserverMobile(this);

    plPlayerController?.isLive = false;

    if (PipOverlayService.isCurrentOwner(videoDetailController)) {
      videoDetailController.playerStatus = plPlayerController?.playerStatus;
      _pipRestoreInFlight = PipOverlayService.transition.beginRestore();
      if (_pipRestoreInFlight) {
        _schedulePipRestoreAttach();
      } else {
        PipOverlayService.stopPip(MiniPlayerExit.restored);
        plPlayerController?.controls = false;
      }
    } else {
      _pipRestoreInFlight = false;
      if (PipOverlayService.isInPipMode) {
        PipOverlayService.stopPip(MiniPlayerExit.preempted);
        _pipRetryPending = true;
      }
    }
    // 视频页返回时，若直播小窗仍在运行，也需关闭
    if (LivePipOverlayService.isInPipMode) {
      LivePipOverlayService.stopLivePip(callOnClose: true, immediate: true);
    }

    // 设置页可能改了「智能防挡」开关，回到本页时对齐一次
    videoDetailController.danmakuMaskController.syncEnabledFromPreference(
      videoDetailController.plPlayerController.positionInMilliseconds,
    );

    _setPlayCallBack();

    introController.startTimer();

    // 重新恢复 SponsorBlock (针对常规导航返回)
    if (videoDetailController.plPlayerController.enableSponsorBlock &&
        videoDetailController.segmentList.isNotEmpty) {
      videoDetailController.initSkip();
    }

    if (mounted &&
        PlatformUtils.isAndroid &&
        !videoDetailController.setSystemBrightness) {
      if (videoDetailController.brightness != null) {
        plPlayerController?.brightness.value =
            videoDetailController.brightness!;
        if (videoDetailController.brightness != -1.0) {
          ScreenBrightnessPlatform.instance.setApplicationScreenBrightness(
            videoDetailController.brightness!,
          );
        } else {
          ScreenBrightnessPlatform.instance.resetApplicationScreenBrightness();
        }
      } else {
        ScreenBrightnessPlatform.instance.resetApplicationScreenBrightness();
      }
    }

    // 消费听视频页写回的待同步进度（普通子页或应用内小窗返回时为 null，避免误回拨）
    final Duration? audioSyncPos = videoDetailController
        .consumePendingAudioSyncPosition();

    // 检查并恢复播放器实例
    // 场景：1. 播放器被销毁（小窗关闭） 2. 播放器被抢占（在其它页面播放了新的视频/直播）
    bool needsRecovery = false;
    if (plPlayerController?.videoPlayerController == null) {
      needsRecovery = true;
    } else if (plPlayerController!.isLive ||
        plPlayerController!.cid != videoDetailController.cid.value) {
      needsRecovery = true;
    }

    if (needsRecovery) {
      _logSponsorBlock('Player needs recovery (disposed or content mismatch)');
      await videoDetailController.playerInit(
        autoplay: videoDetailController.playerStatus?.isPlaying ?? false,
      );
      plPlayerController = videoDetailController.plPlayerController;
    } else {
      // 场景 3：直接恢复关联的小窗/后台播放器，确保界面正常显示
      // 由于小窗可能刚刚被关闭（OverlayEntry 移除），延迟一帧再展开主页播放器，
      // 确保移除生效后两份播放器副本不会同帧共存
      _logSponsorBlock('Restoring current player (delayed refresh)');
      if (audioSyncPos != null) {
        plPlayerController!.position.value = audioSyncPos.inSeconds;
        videoDetailController.danmakuMaskController.updatePosition(
          audioSyncPos,
        );
        if (plPlayerController!.playerStatus.isCompleted &&
            plPlayerController!.durationInMilliseconds > 0 &&
            plPlayerController!.durationInMilliseconds -
                    audioSyncPos.inMilliseconds >
                1000) {
          plPlayerController!.playerStatus = PlayerStatus.paused;
        }
        await plPlayerController!.seekTo(audioSyncPos, userInitiated: true);
        if (!mounted || !isShowing) return;
      }
      // 统一对账：以离开页面/小窗时记录的期望状态为准，对齐实际播放状态。
      // 期望播放但实际暂停（如 didPushNext 未进小窗时暂停、关小窗时暂停）→ 恢复播放；
      // 期望暂停但实际播放 → 暂停（原上游保底暂停的语义）
      final expected = videoDetailController.playerStatus;
      if (expected != null &&
          expected.isPlaying != plPlayerController!.playerStatus.isPlaying) {
        if (expected.isPlaying) {
          plPlayerController!.play();
        } else {
          plPlayerController!.pause();
        }
      }
      // 如果播放器（应）处于播放状态，临时启用 autoPlay 以确保 UI 正确显示
      if (expected?.isPlaying ?? plPlayerController!.playerStatus.isPlaying) {
        videoDetailController.autoPlay = true;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        videoDetailController.videoState.value = true;
        videoDetailController.videoState.notifyMutation();
        // 强制触发一次同步 UI 刷新，确保 sliver 和 layout 正确响应
        setState(() {});
      });
    }

    _syncCurrentMediaSessionOnResume();

    videoDetailController.bindNeedsPlayerInit();
    // 重注册全屏画质切换回调。
    // PlPlayerController 是单例，新视频页面 push 时会覆盖回调为其 controller 的闭包，
    // 返回本页后必须重新注册，否则进入全屏时会使用错误 controller 的数据。
    if (PlatformUtils.isAndroid || PlatformUtils.isIOS) {
      videoDetailController.setupFullScreenQualitySwitch();
    }

    plPlayerController
      ?..addStatusListener(playerListener)
      ..addPositionListener(positionListener);

    if (!videoDetailController.autoPlay &&
        videoDetailController.plPlayerController.preInitPlayer &&
        !videoDetailController.isQuerying &&
        videoDetailController.videoUrl != null) {
      videoDetailController.playerInit();
    }

    // 无论进入哪个分支，最后都刷新一下 UI
    if (mounted) setState(() {});

    // 不在此处重试 _startInAppPipIfNeeded。
    // didPopNext 是"返回到本页面"的回调，无法预知用户接下来是停留还是继续返回。
    // 若立即重试，会在用户停在本页时把视频错误地送入 PiP。
    // _pipRetryPending 留待 _onPopInvokedWithResult 消费——只有用户真正继续 pop 时才重试。
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (videoDetailController.removeSafeArea) {
      padding = .zero;
    } else {
      padding = MediaQuery.viewPaddingOf(context);
    }

    final size = MediaQuery.sizeOf(context);
    maxWidth = size.width;
    maxHeight = size.height;
    isWindowMode = MaxScreenSize.isWindowMode(
      width: maxWidth * videoDetailController.uiScale,
      height: maxHeight * videoDetailController.uiScale,
    );
    videoDetailController.plPlayerController.screenRatio = maxHeight / maxWidth;

    videoDetailController.isPortrait = isPortrait = maxHeight >= maxWidth;
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _layoutVideo();

    theme = videoDetailController.plPlayerController.darkVideoPage
        ? appTheme.darkTheme
        : Theme.of(context);
  }

  bool removeAppBar(bool isFullScreen) =>
      PlatformUtils.isDesktop ||
      videoDetailController.removeSafeArea ||
      (isWindowMode && isFullScreen && !isPortrait);

  Widget get childWhenDisabled {
    return SignalBuilder(
      builder: (_) {
        final isFullScreen = this.isFullScreen;
        return SimpleScaffold(
          appBar: removeAppBar(isFullScreen)
              ? null
              : SignalBuilder(
                  builder: (_) {
                    final scrollRatio = videoDetailController.scrollRatio.value;
                    final brightness = colorScheme.brightness;
                    final Brightness statusBarBrightness;
                    final Brightness statusBarIconBrightness;
                    final backgroundColor = isPortrait && scrollRatio > 0
                        ? Color.lerp(
                            Colors.black,
                            colorScheme.surface,
                            scrollRatio,
                          )!
                        : Colors.black;
                    if (isPortrait && scrollRatio >= 0.5) {
                      statusBarBrightness = brightness;
                      statusBarIconBrightness = brightness.reverse;
                    } else {
                      statusBarBrightness = .dark;
                      statusBarIconBrightness = .light;
                    }
                    return SimpleAppBar(
                      height: padding.top,
                      backgroundColor: backgroundColor,
                      brightness: brightness,
                      statusBarBrightness: statusBarBrightness,
                      statusBarIconBrightness: statusBarIconBrightness,
                    );
                  },
                ),
          body: ExtendedNestedScrollView(
            onlyOneScrollInBody: true,
            physics: platformClampingPhysics,
            key: _ownedKey(videoDetailController.scrollKey),
            // 共享 ScrollController 同时挂两个滚动视图会触发单 position 断言，非 owner 不接
            controller: _isPageOwner ? videoDetailController.scrollCtr : null,
            scrollBehavior: const NoOverscrollIndicator(),
            pinnedHeaderSliverHeightBuilder: (_) {
              if (this.isFullScreen || !isPortrait) {
                return maxHeight -
                    (isWindowMode && !isPortrait ? 0 : padding.top);
              }
              if (_header.pinned) return _header.extent;
              return (plPlayerController?.playerStatus.isPlaying ?? false)
                  ? _header.minimum
                  : kToolbarHeight;
            },
            headerSliverBuilder: (context, innerBoxIsScrolled) {
              final height = isFullScreen || !isPortrait
                  ? maxHeight - (isWindowMode && !isPortrait ? 0 : padding.top)
                  : _header.extent;
              return [
                VideoHeader(
                  minExtent: kToolbarHeight,
                  maxExtent: height,
                  minVideoHeight: _header.minimum,
                  onScrollRatioChanged: videoDetailController.scrollRatio.set,
                  child: Stack(
                    clipBehavior: .none,
                    children: [
                      // 溢出垫层，解决预测性返回缩放动画时的亚像素白缝
                      const Positioned(
                        top: -1,
                        left: 0,
                        right: 0,
                        height: 2,
                        child: DecoratedBox(
                          decoration: BoxDecoration(color: Colors.black),
                        ),
                      ),
                      SizedBox(
                        width: maxWidth,
                        height: height,
                        child: DecoratedBox(
                          decoration: const BoxDecoration(color: Colors.black),
                          child: videoPlayer(width: maxWidth, height: height),
                        ),
                      ),
                      _buildHeaderOverlay(),
                    ],
                  ),
                ),
              ];
            },
            body: MiniScaffold(
              key: _ownedKey(videoDetailController.childKey),
              body: Column(
                children: [
                  buildTabBar(onTap: videoDetailController.animToTop),
                  Expanded(
                    child: wrapTabContent(
                      tabBarView(
                        hitTestBehavior: .translucent,
                        controller: _tabs,
                        children: [
                          videoIntro(isHorizontal: false, needCtr: false),
                          if (videoDetailController.showReply)
                            videoReplyPanel(isNested: true),
                          if (_shouldShowSeasonPanel) seasonPanel,
                        ],
                      ),
                      // 竖屏：简介/评论滚整页，播放列表滚自身列表
                      resolveCtr: () {
                        final idx = _tabs.index;
                        return _shouldShowSeasonPanel &&
                                idx == (videoDetailController.showReply ? 2 : 1)
                            ? _seasonScrollCtr()
                            : videoDetailController.scrollCtr;
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverlayToolBar(double scrollRatio) {
    final IconData icon;
    final String playStat;
    if (videoDetailController.playedTime == null) {
      icon = Icons.play_arrow_rounded;
      playStat = tr('player.start');
    } else if (plPlayerController!.isCompleted) {
      icon = CustomIcons.replay_rounded;
      playStat = tr('player.replay');
    } else {
      icon = Icons.play_arrow_rounded;
      playStat = tr('player.resume');
    }
    final playBtn = Row(
      spacing: 2,
      mainAxisSize: .min,
      children: [
        Icon(icon, color: colorScheme.primary),
        Text(
          playStat,
          style: TextStyle(color: colorScheme.primary),
        ),
      ],
    );
    return Opacity(
      opacity: videoDetailController.scrollRatio.value,
      child: Container(
        color: colorScheme.surface,
        alignment: .topCenter,
        child: SizedBox(
          height: kToolbarHeight,
          child: Stack(
            clipBehavior: .none,
            children: [
              Align(
                alignment: .centerLeft,
                child: Row(
                  mainAxisSize: .min,
                  children: [
                    SizedBox(
                      width: 42,
                      height: 34,
                      child: IconButton(
                        tooltip: tr('pages.video.view.tooltip_572cf45b'),
                        icon: Icon(
                          FontAwesomeIcons.arrowLeft,
                          size: 15,
                          color: colorScheme.onSurface,
                        ),
                        onPressed: () => finishRoute(context),
                      ),
                    ),
                    SizedBox(
                      width: 42,
                      height: 34,
                      child: IconButton(
                        tooltip: tr('pages.video.view.tooltip_5ff221f0'),
                        icon: Icon(
                          FontAwesomeIcons.house,
                          size: 15,
                          color: colorScheme.onSurface,
                        ),
                        onPressed:
                            videoDetailController.plPlayerController.onCloseAll,
                      ),
                    ),
                  ],
                ),
              ),
              Center(child: playBtn),
              Align(
                alignment: .centerRight,
                child: videoDetailController.playedTime == null
                    ? _moreBtn(colorScheme.onSurface)
                    : SizedBox(
                        width: 42,
                        height: 34,
                        child: IconButton(
                          tooltip: tr('pages.video.view.tooltip_86ffbbfc'),
                          style: const ButtonStyle(
                            padding: WidgetStatePropertyAll(EdgeInsets.zero),
                          ),
                          onPressed: () =>
                              (videoDetailController.headerCtrKey.currentState
                                      as HeaderControlState?)
                                  ?.showSettingSheet(),
                          icon: Icon(
                            Icons.more_vert_outlined,
                            size: 19,
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderOverlay() {
    return SignalBuilder(
      builder: (_) {
        final scrollRatio = videoDetailController.scrollRatio.value;
        if (scrollRatio == 0) {
          return const SizedBox.shrink();
        }
        return Positioned.fill(
          bottom: -1,
          child: GestureDetector(
            onTap: () {
              if (!videoDetailController.isFileSource) {
                if (videoDetailController.isQuerying) {
                  if (kDebugMode) {
                    debugPrint('handlePlay: querying');
                  }
                  return;
                }
                if (videoDetailController.videoUrl == null ||
                    videoDetailController.audioUrl == null) {
                  if (kDebugMode) {
                    debugPrint('handlePlay: videoUrl/audioUrl not initialized');
                  }
                  videoDetailController.queryVideoUrl();
                  return;
                }
              }
              if (plPlayerController == null ||
                  videoDetailController.playedTime == null) {
                handlePlay();
              } else {
                plPlayerController!.onDoubleTapCenter();
              }
            },
            behavior: .opaque,
            child: _buildOverlayToolBar(scrollRatio),
          ),
        );
      },
    );
  }

  Widget get childWhenDisabledLandscape => SignalBuilder(
    builder: (_) {
      final isFullScreen = this.isFullScreen;
      return SimpleScaffold(
        appBar: removeAppBar(isFullScreen)
            ? null
            : SimpleAppBar(
                height: padding.top,
                brightness: colorScheme.brightness,
              ),
        body: Padding(
          padding: isFullScreen
              ? EdgeInsets.zero
              : padding.copyWith(top: 0, bottom: 0),
          child: childWhenDisabledLandscapeInner(isFullScreen),
        ),
      );
    },
  );

  Widget childSplit(double ratio) {
    final double videoHeight = maxHeight - padding.vertical;
    final double width = videoHeight * ratio;
    final videoWidth = isFullScreen ? maxWidth : width;
    final introWidth = maxWidth - width - padding.horizontal;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: videoWidth,
          height: videoHeight,
          child: videoPlayer(width: videoWidth, height: videoHeight),
        ),
        Offstage(
          offstage: isFullScreen,
          child: SizedBox(
            width: introWidth,
            height: maxHeight - padding.top,
            child: MiniScaffold(
              key: _ownedKey(videoDetailController.childKey),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildTabBar(),
                  Expanded(
                    child: wrapTabContent(
                      tabBarView(
                        controller: _tabs,
                        children: [
                          videoIntro(width: introWidth, height: maxHeight),
                          if (videoDetailController.showReply)
                            videoReplyPanel(),
                          if (_shouldShowSeasonPanel) seasonPanel,
                        ],
                      ),
                      resolveCtr: _landscapeTabScrollCtr,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget childWhenDisabledLandscapeInner(bool isFullScreen) {
    if (enableVerticalExpand) {
      return SignalBuilder(
        builder: (_) {
          if (videoDetailController.isVertical.value && !isPortrait) {
            final double videoHeight = maxHeight - padding.vertical;
            final double width = videoHeight / Style.aspectRatio16x9;
            final videoWidth = isFullScreen ? maxWidth : width;
            final introWidth = (maxWidth - padding.horizontal - width) / 2;
            final introHeight = maxHeight - padding.top;
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Offstage(
                  offstage: isFullScreen,
                  child: SizedBox(
                    width: introWidth,
                    height: introHeight,
                    child: videoIntro(width: introWidth, height: introHeight),
                  ),
                ),
                SizedBox(
                  width: videoWidth,
                  height: videoHeight,
                  child: videoPlayer(width: videoWidth, height: videoHeight),
                ),
                Offstage(
                  offstage: isFullScreen,
                  child: SizedBox(
                    width: introWidth,
                    height: introHeight,
                    child: MiniScaffold(
                      key: _ownedKey(videoDetailController.childKey),
                      body: Column(
                        children: [
                          buildTabBar(showIntro: false),
                          Expanded(
                            child: wrapTabContent(
                              tabBarView(
                                controller: _tabs,
                                children: [
                                  if (videoDetailController.showReply)
                                    videoReplyPanel(),
                                  if (_shouldShowSeasonPanel) seasonPanel,
                                ],
                              ),
                              resolveCtr: () {
                                final idx = _tabs.index;
                                if (videoDetailController.showReply &&
                                    idx == 0) {
                                  return _videoReplyController.scrollController;
                                }
                                return _shouldShowSeasonPanel &&
                                        idx ==
                                            (videoDetailController.showReply
                                                ? 1
                                                : 0)
                                    ? _seasonScrollCtr()
                                    : null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          return _childWhenDisabledLandscapeInner(isFullScreen);
        },
      );
    }
    return _childWhenDisabledLandscapeInner(isFullScreen);
  }

  Widget _childWhenDisabledLandscapeInner(bool isFullScreen) {
    double width =
        clampDouble(maxHeight / maxWidth * 1.08, 0.5, 0.7) * maxWidth;
    if (maxWidth >= 560) {
      width = maxWidth - clampDouble(maxWidth - width, 280, 425);
    }
    if (width / Style.aspectRatio16x9 > maxHeight) {
      return childSplit(Style.aspectRatio16x9);
    }
    final showIntro =
        videoDetailController.isUgc && videoDetailController.showRelatedVideo;
    final showSeason = _shouldShowSeasonPanel;
    final tabCount =
        (videoDetailController.isFileSource || showIntro ? 1 : 0) +
        (videoDetailController.showReply ? 1 : 0) +
        (showSeason ? 1 : 0);
    final textScale = max(1.0, MediaQuery.textScalerOf(context).scale(13) / 13);
    return VideoPaneResizer(
      minRightWidth: max(320, tabCount * 96.0 + 116) * textScale,
      key: _isPageOwner ? _paneResizerKey : null,
      enabled: _isPageRatioEnabled,
      automaticWidth: width,
      hasIntro: !videoDetailController.isFileSource,
      readRatio: () => Pref.videoPaneRatio,
      saveRatio: Pref.saveVideoPaneRatio,
      onSaveError: () =>
          SmartDialog.showToast(tr('pages.video.view.showtoast_137c328b')),
      readShowDragHandle: () => Pref.videoPaneShowDragHandle,
      saveShowDragHandle: Pref.saveVideoPaneShowDragHandle,
      builder: (width, size, highlightRightPane) => _buildLandscapePanes(
        isFullScreen: isFullScreen,
        width: width,
        size: size,
        showIntro: showIntro,
        showSeason: showSeason,
        highlightRightPane: highlightRightPane,
      ),
    );
  }

  Widget _buildLandscapePanes({
    required bool isFullScreen,
    required double width,
    required Size size,
    required bool showIntro,
    required bool showSeason,
    required bool highlightRightPane,
  }) {
    final videoWidth = isFullScreen ? size.width : width;
    final height = width / Style.aspectRatio16x9;
    final videoHeight = isFullScreen ? size.height : height;
    final introHeight = max(0.0, size.height - height);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: videoWidth,
              height: videoHeight,
              child: videoPlayer(width: videoWidth, height: videoHeight),
            ),
            if (!videoDetailController.isFileSource)
              Offstage(
                offstage: isFullScreen,
                child: SizedBox(
                  width: width,
                  height: introHeight,
                  child: videoIntro(
                    width: width,
                    height: introHeight,
                    needRelated: false,
                    needCtr: false,
                  ),
                ),
              ),
          ],
        ),
        Offstage(
          offstage: isFullScreen,
          child: SizedBox(
            width: max(0.0, size.width - width),
            height: size.height,
            child: AnimatedContainer(
              duration: AppMotion.duration(context),
              curve: Curves.easeOutCubic,
              color: highlightRightPane
                  ? colorScheme.surfaceContainerLow
                  : colorScheme.surfaceContainerLow.withValues(alpha: 0),
              child: MiniScaffold(
                key: _ownedKey(videoDetailController.childKey),
                body: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    buildTabBar(
                      introText: tr('video.tab.related'),
                      showIntro: videoDetailController.isFileSource
                          ? true
                          : showIntro,
                    ),
                    Expanded(
                      child: wrapTabContent(
                        tabBarView(
                          controller: _tabs,
                          children: [
                            if (videoDetailController.isFileSource)
                              localIntroPanel()
                            else if (showIntro)
                              KeepAliveWrapper(
                                child: CustomScrollView(
                                  key: const PageStorageKey(
                                    CommonIntroController,
                                  ),
                                  controller: videoDetailController
                                      .effectiveIntroScrollCtr,
                                  slivers: [
                                    RelatedVideoPanel(
                                      key: videoRelatedKey,
                                      related: videoDetailController.related,
                                    ),
                                  ],
                                ),
                              ),
                            if (videoDetailController.showReply)
                              videoReplyPanel(),
                            if (showSeason) seasonPanel,
                          ],
                        ),
                        resolveCtr: _landscapeTabScrollCtr,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget get childWhenDisabledAlmostSquare => SignalBuilder(
    builder: (_) {
      final isFullScreen = this.isFullScreen;
      return SimpleScaffold(
        appBar: removeAppBar(isFullScreen)
            ? null
            : SimpleAppBar(
                height: padding.top,
                brightness: colorScheme.brightness,
              ),
        body: Padding(
          padding: isFullScreen
              ? EdgeInsets.zero
              : padding.copyWith(top: 0, bottom: 0),
          child: childWhenDisabledAlmostSquareInner(isFullScreen),
        ),
      );
    },
  );

  Widget childWhenDisabledAlmostSquareInner(bool isFullScreen) {
    if (enableVerticalExpand) {
      return SignalBuilder(
        builder: (_) {
          if (videoDetailController.isVertical.value && !isPortrait) {
            return childSplit(9 / 16);
          }

          return _childWhenDisabledAlmostSquareInner(isFullScreen);
        },
      );
    }

    return _childWhenDisabledAlmostSquareInner(isFullScreen);
  }

  Widget _childWhenDisabledAlmostSquareInner(bool isFullScreen) {
    final shouldShowSeasonPanel = _shouldShowSeasonPanel;
    final double height = maxHeight / 2.5;
    final videoHeight = isFullScreen
        ? maxHeight - (isWindowMode && !isPortrait ? 0 : padding.top)
        : height;
    final bottomHeight = maxHeight - height - padding.top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: maxWidth,
          height: videoHeight,
          child: videoPlayer(width: maxWidth, height: videoHeight),
        ),
        Offstage(
          offstage: isFullScreen,
          child: SizedBox(
            width: maxWidth - padding.horizontal,
            height: bottomHeight,
            child: MiniScaffold(
              key: _ownedKey(videoDetailController.childKey),
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildTabBar(needIndicator: false),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: videoIntro(
                            width: () {
                              double flex = 1;
                              if (videoDetailController.showReply) flex++;
                              if (shouldShowSeasonPanel) flex++;
                              return maxWidth / flex;
                            }(),
                            height: bottomHeight,
                          ),
                        ),
                        if (videoDetailController.showReply)
                          Expanded(child: videoReplyPanel()),
                        if (shouldShowSeasonPanel) Expanded(child: seasonPanel),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget manualPlayerWidget(double height) => SignalBuilder(
    builder: (_) {
      if (!videoDetailController.autoPlay) {
        return Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: kToolbarHeight,
              child: Row(
                children: [
                  SizedBox(
                    width: 42,
                    height: 34,
                    child: IconButton(
                      tooltip: tr('pages.video.view.tooltip_572cf45b'),
                      icon: const Icon(
                        FontAwesomeIcons.arrowLeft,
                        size: 15,
                        color: Colors.white,
                        shadows: [Shadow(blurRadius: 1.5, color: Colors.black)],
                      ),
                      onPressed: () => finishRoute(context),
                    ),
                  ),
                  SizedBox(
                    width: 42,
                    height: 34,
                    child: IconButton(
                      tooltip: tr('pages.video.view.tooltip_5ff221f0'),
                      icon: const Icon(
                        FontAwesomeIcons.house,
                        size: 15,
                        color: Colors.white,
                        shadows: [Shadow(blurRadius: 1.5, color: Colors.black)],
                      ),
                      onPressed:
                          videoDetailController.plPlayerController.onCloseAll,
                    ),
                  ),
                  const Spacer(),
                  _moreBtn(
                    Colors.white,
                    shadows: const [
                      Shadow(blurRadius: 1.5, color: Colors.black),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(right: 12, top: height - 70, child: const PlayIcon()),
          ],
        );
      }
      return const SizedBox.shrink();
    },
  );

  Widget _moreBtn(
    Color color, {
    List<Shadow>? shadows,
  }) => StaticPopupMenuButton(
    icon: Icon(size: 22, Icons.more_vert, color: color, shadows: shadows),
    itemBuilder: (BuildContext context) => <PopupMenuEntry>[
      if (_canAdjustPageRatio)
        PopupMenuItem(
          onTap: _showPageRatio,
          child: Text(tr('pages.video.view.text_6afd199c')),
        ),
      PopupMenuItem(
        onTap: introController.viewLater,
        child: Text(tr('pages.video.view.text_5d2cb017')),
      ),
      if (videoDetailController.epId == null)
        PopupMenuItem(
          onTap: () => videoDetailController.showNoteList(context),
          child: Text(tr('pages.video.view.text_2945da54')),
        ),
      if (!videoDetailController.isFileSource)
        PopupMenuItem(
          onTap: () => videoDetailController.onDownload(this.context),
          child: Text(tr('pages.video.view.text_b573aaac')),
        ),
      if (videoDetailController.cover.value.isNotEmpty)
        PopupMenuItem(
          onTap: () =>
              ImageUtils.downloadImg([videoDetailController.cover.value]),
          child: Text(tr('pages.video.view.text_76be3496')),
        ),
      if (!videoDetailController.isFileSource && videoDetailController.isUgc)
        PopupMenuItem(
          onTap: videoDetailController.toAudioPage,
          child: Text(tr('pages.video.view.text_093559db')),
        ),
      PopupMenuItem(
        onTap: () {
          if (!activeAccounts.main.isLogin) {
            SmartDialog.showToast(tr('pages.video.view.showtoast_14a2c5dc'));
          } else {
            reportVideo(videoDetailController.aid);
          }
        },
        child: Text(tr('pages.video.view.text_d2433b5a')),
      ),
    ],
  );

  // Keep the outgoing image when the player replaces the loading placeholder.
  final _startupCoverKey = GlobalKey();

  Widget _startupCover(double width, double height) => FirstFrameCover(
    key: _startupCoverKey,
    frame: videoDetailController.firstFrame,
    child: Builder(
      builder: (_) {
        Widget networkCover() => SignalBuilder(
          builder: (_) => NetworkImgLayer(
            src: videoDetailController.cover.value,
            type: .emote,
            width: width,
            height: height,
            quality: 60,
            cacheWidth: true,
            fadeInDuration: Duration.zero,
            fadeOutDuration: Duration.zero,
            getPlaceHolder: () => Center(child: Image.asset(Assets.loading)),
          ),
        );
        final file = videoDetailController.initialCoverFile;
        return file == null
            ? networkCover()
            : Image.file(
                file,
                width: width,
                height: height,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => networkCover(),
              );
      },
    ),
  );

  Widget plPlayer({
    required double width,
    required double height,
    bool isPipMode = false,
  }) {
    // 非 owner 页（同一 controller 的另一个驻栈页面正在前台）不构建播放器副本：
    // 既不能挂 videoPlayerKey/headerCtrKey 去抢 element，也不该为同一播放器
    // 单例再渲染一份 PLVideoPlayer。build() 的 isPipMode 分支与各布局都经此方法
    if (!_isPageOwner) {
      return const SizedBox.shrink();
    }
    // 小窗内容已轻量化（PipMiniVideoContent），本方法只服务页面副本，
    // videoPlayerKey 不再有共享冲突，同时兼任收起源矩形/归位目标矩形的量取锚点
    final Widget player = popScope(
      key: videoDetailController.videoPlayerKey,
      canPop: _canPopPage,
      onPopInvokedWithResult: _onPopInvokedWithResult,
      child: SignalBuilder(
        builder: (_) =>
            (!isPipMode && !videoDetailController.videoState.value) ||
                !videoDetailController.autoPlay ||
                plPlayerController?.videoController == null
            ? (!isPipMode && videoDetailController.autoPlay
                  ? IgnorePointer(child: _startupCover(width, height))
                  : const SizedBox.shrink())
            : PLVideoPlayer(
                startupCover: isPipMode ? null : _startupCover(width, height),
                maxWidth: width,
                maxHeight: height,
                isPipMode: isPipMode,
                plPlayerController: plPlayerController!,
                videoDetailController: videoDetailController,
                introController: introController,
                headerControl: HeaderControl(
                  key: videoDetailController.headerCtrKey,
                  isPortrait: isPortrait,
                  controller: videoDetailController.plPlayerController,
                  intro: introController,
                  canAdjustPageRatio: () => _canAdjustPageRatio,
                  onAdjustPageRatio: _showPageRatio,
                ),
                danmuWidget: isPipMode && pipNoDanmaku
                    ? null
                    : SignalBuilder(
                        builder: (_) => PlDanmaku(
                          key: ValueKey(videoDetailController.cid.value),
                          isPipMode: isPipMode,
                          aid: videoDetailController.aid,
                          cid: videoDetailController.cid.value,
                          playerController: plPlayerController!,
                          isFullScreen: plPlayerController!.isFullScreen.value,
                          isFileSource: videoDetailController.isFileSource,
                          size: Size(width, height),
                        ),
                      ),
                showEpisodes: showEpisodes,
                showViewPoints: showViewPoints,
              ),
      ),
    );
    // 归位动画中：透明占位参与布局（供量取目标矩形）但不可见不可点，
    // 小窗是唯一可见端，恢复握手完成后亮出
    return _pipRestoreInFlight
        ? IgnorePointer(child: Opacity(opacity: 0, child: player))
        : player;
  }

  late ThemeData theme;
  ColorScheme get colorScheme => theme.colorScheme;
  late bool isPortrait;
  late double maxWidth;
  late double maxHeight;
  bool isWindowMode = false;
  late EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    Widget child;
    if (videoDetailController.plPlayerController.isPipMode) {
      child = plPlayer(width: maxWidth, height: maxHeight, isPipMode: true);
    } else if (!videoDetailController.horizontalScreen) {
      child = childWhenDisabled;
    } else if (maxWidth / maxHeight >= kScreenRatio) {
      child = childWhenDisabledLandscape;
    } else if (maxWidth / Style.aspectRatio16x9 < 0.4 * maxHeight) {
      child = childWhenDisabled;
    } else {
      child = childWhenDisabledAlmostSquare;
    }
    if (videoDetailController.plPlayerController.keyboardControl) {
      child = PlayerFocus(
        plPlayerController: videoDetailController.plPlayerController,
        introController: introController,
        onSendDanmaku: () =>
            videoDetailController.showShootDanmakuSheet(context),
        focusNode: playerFocusNode,
        canPlay: () {
          if (videoDetailController.autoPlay) {
            return true;
          }
          handlePlay();
          return false;
        },
        onSkipSegment: videoDetailController.onSkipSegment,
        child: child,
      );
    }
    final page = videoDetailController.plPlayerController.darkVideoPage
        ? Theme(data: theme, child: child)
        : child;
    // 页面根参照系：归位目标矩形以此量取（规避路由转场期间的整页偏移）
    return KeyedSubtree(
      key: _pageRootKey,
      child: TriplePress(target: introController, child: page),
    );
  }

  /// 包住 tab 内容区：方向键滚动当前激活 tab 的内容。
  /// [resolveCtr] 按布局分支返回该 tab 的滚动目标，null 时放行（音量控制）
  Widget wrapTabContent(
    Widget child, {
    required ScrollController? Function() resolveCtr,
  }) {
    return KeyboardScrollable(
      controller: resolveCtr,
      focusNode: tabContentFocusNode,
      child: child,
    );
  }

  /// 横屏 tab 滚动目标：简介/相关视频 → 简介滚动，评论 → 评论滚动
  ScrollController? _landscapeTabScrollCtr() {
    final idx = _tabs.index;
    if (idx == 0) {
      return videoDetailController.effectiveIntroScrollCtr;
    }
    if (videoDetailController.showReply && idx == 1) {
      return _videoReplyController.scrollController;
    }
    return _shouldShowSeasonPanel &&
            idx == (videoDetailController.showReply ? 2 : 1)
        ? _seasonScrollCtr()
        : null;
  }

  /// 播放列表 tab 的滚动目标：EpisodePanel 当前子列表
  ScrollController? _seasonScrollCtr() {
    final type = !videoDetailController.isUgc
        ? EpisodeType.pgc
        : ugcIntroController.videoDetail.peek().ugcSeason != null
        ? EpisodeType.season
        : EpisodeType.part;
    return _episodeKeys[type]?.currentState?.activeScrollController;
  }

  Widget buildTabBar({
    bool needIndicator = true,
    String? introText,
    bool showIntro = true,
    VoidCallback? onTap,
  }) {
    final tabs = [
      if (showIntro)
        (
          isReply: false,
          isIntro: true,
          label: videoDetailController.isFileSource
              ? tr('video.tab.offline')
              : introText ?? tr('video.tab.intro'),
        ),
      if (videoDetailController.showReply)
        (isReply: true, isIntro: false, label: ''),
      if (_shouldShowSeasonPanel)
        (isReply: false, isIntro: false, label: tr('video.tab.playlist')),
    ];
    if (_tabs.length != tabs.length) {
      _tabs.dispose();
      _tabs = _makeTabs(tabs.length);
    }

    Widget tabBar() {
      final flag = !needIndicator || tabs.length == 1;
      return TabBar(
        padding: .zero,
        dividerHeight: 0,
        labelPadding: .zero,
        dividerColor: Colors.transparent,
        controller: _tabs,
        indicator: flag ? const BoxDecoration() : null,
        labelColor: flag ? colorScheme.onSurface : null,
        labelStyle:
            TabBarTheme.of(context).labelStyle?.copyWith(fontSize: 13) ??
            const TextStyle(fontSize: 13),
        onTap: (value) {
          // 切 tab 后免点击直接支持方向键滚动：焦点交给 tab 内容区
          if (value != _tabs.index) {
            tabContentFocusNode.requestFocus();
          }
          void animToTop() {
            if (onTap != null) {
              onTap();
              return;
            }
            final tab = tabs[value];
            if (videoDetailController.isFileSource || tab.isIntro) {
              videoDetailController.introScrollCtr?.animToTop();
            } else if (tab.isReply) {
              _videoReplyController.animateToTop();
            }
          }

          if (flag) {
            animToTop();
          } else if (!_tabs.indexIsChanging) {
            animToTop();
          }
        },
        tabs: tabs.map((tab) {
          if (tab.isReply) {
            return SignalBuilder(
              builder: (_) {
                final count = _videoReplyController.count.value;
                return Tab(
                  child: Text(
                    tr('pages.video.view.text_ab250e6e', [
                      count == -1 ? '' : ' ${NumUtils.numFormat(count)}',
                    ]),
                    softWrap: false,
                    overflow: .visible,
                  ),
                );
              },
            );
          } else {
            return Tab(
              child: Text(tab.label, softWrap: false, overflow: .visible),
            );
          }
        }).toList(),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: theme.dividerColor.withValues(alpha: 0.1)),
        ),
      ),
      child: SizedBox(
        height: 45,
        child: Row(
          children: [
            if (tabs.isEmpty)
              const Spacer()
            else
              Expanded(
                child: Align(
                  alignment: .centerLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 96.0 * tabs.length),
                    child: tabBar(),
                  ),
                ),
              ),
            SizedBox(
              height: 32,
              child: TextButton(
                style: const ButtonStyle(
                  padding: WidgetStatePropertyAll(.zero),
                ),
                onPressed: () =>
                    videoDetailController.showShootDanmakuSheet(context),
                child: Text(
                  tr('pages.video.view.text_cc6c505f'),
                  style: TextStyle(
                    fontSize: 12,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
            SizedBox.square(
              dimension: 38,
              child: SignalBuilder(
                builder: (_) {
                  final ctr = videoDetailController.plPlayerController;
                  final enableShowDanmaku = ctr.enableShowDanmaku.value;
                  return IconButton(
                    onPressed: () {
                      final newVal = !enableShowDanmaku;
                      ctr.enableShowDanmaku.value = newVal;
                      if (!ctr.tempPlayerConf) {
                        prefs.write(K.enableShowDanmaku.to(newVal));
                      }
                    },
                    icon: Icon(
                      size: 22,
                      enableShowDanmaku
                          ? CustomIcons.dm_on
                          : CustomIcons.dm_off,
                      color: enableShowDanmaku
                          ? colorScheme.secondary
                          : colorScheme.outline,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 14),
          ],
        ),
      ),
    );
  }

  Widget videoPlayer({required double width, required double height}) {
    final isFullScreen = this.isFullScreen;
    // 点/悬停视频区 → 归还键盘焦点给播放器（方向键恢复音量控制）
    return MouseRegion(
      onEnter: (_) => playerFocusNode.requestFocus(),
      child: Listener(
        onPointerDown: (_) => playerFocusNode.requestFocus(),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned.fill(
              child: ColoredBox(color: Colors.black, isAntiAlias: false),
            ),

            plPlayer(width: width, height: height),

            SignalBuilder(
              builder: (_) {
                if (!videoDetailController.autoPlay) {
                  return Positioned.fill(
                    child: GestureDetector(
                      onTap: handlePlay,
                      behavior: .opaque,
                      child: SignalBuilder(
                        builder: (_) => NetworkImgLayer(
                          type: .emote,
                          quality: 60,
                          src: videoDetailController.cover.value,
                          width: width,
                          height: height,
                          cacheWidth: true,
                          getPlaceHolder: () =>
                              Center(child: Image.asset(Assets.loading)),
                        ),
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
            manualPlayerWidget(height),
            if (widget.args['coverTag'] case final String tag
                when !isFullScreen &&
                    pageMotionEnabled(context) &&
                    videoDetailController.bvid == widget.args['bvid'])
              Positioned.fill(child: playerCoverTarget(tag)),

            if (videoDetailController.plPlayerController.enableBlock ||
                videoDetailController.continuePlayingPart)
              Positioned(
                left: 16,
                bottom: isFullScreen ? max(75, maxHeight * 0.25) : 75,
                width: MediaQuery.textScalerOf(context).scale(120),
                child: AnimatedList(
                  padding: EdgeInsets.zero,
                  key: _ownedKey(videoDetailController.listKey),
                  reverse: true,
                  shrinkWrap: true,
                  initialItemCount: videoDetailController.listData.length,
                  itemBuilder: (context, index, animation) {
                    return videoDetailController.buildItem(
                      videoDetailController.listData[index],
                      animation,
                    );
                  },
                ),
              ),

            // for debug
            // Positioned(
            //   right: 16,
            //   bottom: 75,
            //   child: FilledButton.tonal(
            //     onPressed: () {
            //       videoDetailController.onAddItem(
            //         SegmentModel(
            //           UUID: '',
            //           segmentType:
            //               SegmentType.values[Utils.random.nextInt(
            //                 SegmentType.values.length,
            //               )],
            //           segment: Pair(first: 0, second: 0),
            //           skipType: SkipType.alwaysSkip,
            //         ),
            //       );
            //     },
            //     child: const Text('skip'),
            //   ),
            // ),
            // Positioned(
            //   right: 16,
            //   bottom: 120,
            //   child: FilledButton.tonal(
            //     onPressed: () {
            //       videoDetailController.onAddItem(2);
            //     },
            //     child: const Text('index'),
            //   ),
            // ),
            SignalBuilder(
              builder: (_) {
                if (videoDetailController.showSteinEdgeInfo.value) {
                  try {
                    return Align(
                      alignment: Alignment.bottomCenter,
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: 16,
                          right: 16,
                          bottom: plPlayerController?.showControls.value == true
                              ? 75
                              : 16,
                        ),
                        child: Wrap(
                          spacing: 25,
                          runSpacing: 10,
                          children: videoDetailController
                              .steinEdgeInfo!
                              .edges!
                              .questions!
                              .first
                              .choices!
                              .map((item) {
                                return FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: .all(.circular(6)),
                                    ),
                                    backgroundColor: theme
                                        .colorScheme
                                        .secondaryContainer
                                        .withValues(alpha: 0.8),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 15,
                                      vertical: 10,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  onPressed: () {
                                    ugcIntroController.onChangeEpisode(
                                      item,
                                      isStein: true,
                                    );
                                    videoDetailController.getSteinEdgeInfo(
                                      item.id,
                                    );
                                  },
                                  child: Text(item.option!),
                                );
                              })
                              .toList(),
                        ),
                      ),
                    );
                  } catch (e) {
                    if (kDebugMode) debugPrint('build stein edges: $e');
                    return const SizedBox.shrink();
                  }
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget localIntroPanel({bool needCtr = true}) {
    return CustomScrollView(
      controller: needCtr
          ? videoDetailController.effectiveIntroScrollCtr
          : null,
      physics: !needCtr ? platformAlwaysClampingPhysics : null,
      key: const PageStorageKey(CommonIntroController),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(top: 7, bottom: padding.bottom + 100),
          sliver: LocalIntroPanel(
            key: videoRelatedKey,
            controller: localIntroController,
          ),
        ),
      ],
    );
  }

  Widget videoIntro({
    double? width,
    double? height,
    bool? isHorizontal,
    bool needRelated = true,
    bool needCtr = true,
  }) {
    if (videoDetailController.isFileSource) {
      return localIntroPanel(needCtr: needCtr);
    }
    Widget child = CustomScrollView(
      key: const PageStorageKey(CommonIntroController),
      controller: needCtr
          ? videoDetailController.effectiveIntroScrollCtr
          : null,
      physics: !needCtr ? platformAlwaysClampingPhysics : null,
      slivers: [
        if (videoDetailController.isUgc) ...[
          UgcIntroPanel(
            key: videoIntroKey,
            controller: ugcIntroController,
            showAiBottomSheet: showAiBottomSheet,
            showAiChatBottomSheet: showAiChatBottomSheet,
            showEpisodes: showEpisodes,
            onShowMemberPage: onShowMemberPage,
            isPortrait: isPortrait,
            isHorizontal: isHorizontal ?? width! / height! >= kScreenRatio,
          ),
          if (needRelated && videoDetailController.showRelatedVideo) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: Style.safeSpace),
                child: Divider(
                  height: 1,
                  indent: 12,
                  endIndent: 12,
                  color: colorScheme.outline.withValues(alpha: .08),
                ),
              ),
            ),
            RelatedVideoPanel(
              key: videoRelatedKey,
              related: videoDetailController.related,
            ),
          ],
        ] else
          PgcIntroPage(
            key: videoIntroKey,
            controller: pgcIntroController,
            showEpisodes: showEpisodes,
            showIntroDetail: showIntroDetail,
            maxWidth: width ?? maxWidth,
            isPortrait: isPortrait,
          ),
        SliverToBoxAdapter(
          child: SizedBox(
            height:
                (videoDetailController.isPlayAll && !isPortrait
                    ? 80
                    : Style.safeSpace) +
                padding.bottom,
          ),
        ),
      ],
    );

    if (videoDetailController.isPlayAll) {
      child = IntroLayout(
        body: child,
        playlist: Padding(
          padding: .only(left: 12, right: 12, bottom: 12 + padding.bottom),
          child: Material(
            type: .transparency,
            child: InkWell(
              onTap: () => videoDetailController.showMediaListPanel(context),
              borderRadius: const .all(.circular(14)),
              child: Container(
                height: 54,
                padding: const .symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer.withValues(alpha: 0.95),
                  borderRadius: const .all(.circular(14)),
                ),
                child: Row(
                  spacing: 10,
                  children: [
                    const Icon(Icons.playlist_play, size: 24),
                    Expanded(
                      child: Text(
                        videoDetailController.watchLaterTitle,
                        style: TextStyle(
                          color: colorScheme.onSecondaryContainer,
                          fontWeight: .bold,
                          letterSpacing: 0.2,
                        ),
                      ),
                    ),
                    const Icon(Icons.keyboard_arrow_up_rounded, size: 26),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    return KeepAliveWrapper(child: child);
  }

  Widget get seasonPanel {
    if (videoDetailController.isUgc) return ugcSeasonPanel;
    return pgcSeasonPanel;
  }

  Widget get pgcSeasonPanel {
    Widget child = EpisodePanel(
      key: _episodeKeys[EpisodeType.pgc],
      type: .pgc,
      isSidePanel: true,
      enableSlide: false,
      introController: introController,
    );
    if (pgcIntroController.pgcItem.hasSeasons) {
      child = Column(
        children: [
          Padding(
            padding: const .only(left: 12, top: 8, right: 12),
            child: Builder(
              builder: (context) {
                return pgc.SeasonPanel(
                  pgcController: pgcIntroController,
                  onSeasonChanged: () {
                    if (context.mounted) (context as Element).markNeedsBuild();
                    final introState = videoIntroKey.currentState;
                    if (introState != null && introState.mounted) {
                      introState.setState(() {});
                    }
                  },
                );
              },
            ),
          ),
          Expanded(child: child),
        ],
      );
    }
    return KeepAliveWrapper(child: child);
  }

  Widget get ugcSeasonPanel {
    final videoDetail = ugcIntroController.videoDetail.peek();
    return KeepAliveWrapper(
      child: Column(
        children: [
          if (videoDetail.hasParts)
            if (videoDetail.ugcSeason != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: PagePanel(
                  showList: false,
                  showEpisodes: showEpisodes,
                  ugcIntroController: ugcIntroController,
                ),
              )
            else
              Expanded(
                child: EpisodePanel(
                  key: _episodeKeys[EpisodeType.part],
                  type: .part,
                  isSidePanel: true,
                  enableSlide: false,
                  onReverse: () => onReversePlay(isSeason: false),
                  introController: introController,
                ),
              ),
          if (videoDetail.ugcSeason != null) ...[
            if (videoDetail.hasParts) ...[
              const SizedBox(height: 8),
              Divider(
                height: 1,
                color: colorScheme.outline.withValues(alpha: 0.1),
              ),
            ],
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: ugc.SeasonPanel(
                canTap: false,
                showEpisodes: showEpisodes,
                ugcIntroController: ugcIntroController,
              ),
            ),
            Expanded(
              child: EpisodePanel(
                key: _episodeKeys[EpisodeType.season],
                type: .season,
                isSidePanel: true,
                enableSlide: false,
                onReverse: () => onReversePlay(isSeason: true),
                introController: introController,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget videoReplyPanel({bool isNested = false}) => VideoReplyPanel(
    key: videoReplyPanelKey,
    isNested: isNested,
    controller: _videoReplyController,
  );

  // ai总结
  void showAiBottomSheet() {
    final current = videoDetailController;
    final part = current.cid.peek();
    videoDetailController.childKey.currentState?.showBottomSheet(
      constraints: const BoxConstraints(),
      (context) => AiConclusionPanel(
        item: ugcIntroController.aiConclusionResult!,
        onSeek: (target) {
          if (mounted && !current.disposed && current.cid.peek() == part) {
            current.seekTo(target);
          }
        },
      ),
    );
  }

  // ai字幕分析
  void showAiChatBottomSheet() {
    videoDetailController.childKey.currentState?.showBottomSheet(
      constraints: const BoxConstraints(),
      (context) => AiChatPage(
        controller: videoDetailController.bindChat(
          DetailChat(videoDetailController),
        ),
      ),
    );
  }

  void showIntroDetail(
    PgcInfoModel videoDetail,
    List<VideoTagItem>? videoTags,
  ) {
    videoDetailController.childKey.currentState?.showBottomSheet(
      constraints: const BoxConstraints(),
      (context) => PgcIntroPanel(item: videoDetail, videoTags: videoTags),
    );
  }

  void showEpisodes({EpisodeType? type, PgcEpisodeType? episodeType}) {
    if (type == null) {
      videoDetailController.showMediaListPanel(context);
      return;
    }
    final isModal = isFullScreen || videoDetailController.showVideoSheet;
    final child = EpisodePanel(
      type: type,
      episodeType: episodeType,
      isSidePanel: false,
      enableSlide: !isModal,
      onReverse: () => onReversePlay(isSeason: type == .season),
      introController: introController,
    );
    if (isModal) {
      showVideoBottomSheet(context, child: child);
    } else {
      videoDetailController.childKey.currentState?.showBottomSheet(
        constraints: const BoxConstraints(),
        (context) => child,
      );
    }
  }

  void onReversePlay({required bool isSeason}) {
    if (isSeason && videoDetailController.isPlayAll) {
      SmartDialog.showToast(tr('pages.video.view.showtoast_3f6a98b5'));
      return;
    }

    final videoDetail = ugcIntroController.videoDetail.value;

    void updateIndex() {
      ugcIntroController.updateIndex(data: videoDetail, force: true);
    }

    if (isSeason) {
      final item =
          videoDetail.ugcSeason!.sections![ugcIntroController.sectionIndex];
      final nextOrder = item.listOrder.next;
      _applyListOrder(
        nextOrder: nextOrder,
        list: item.episodes!,
        getList: () => item.episodes,
        setList: (v) => item.episodes = v,
        backup: item.originalEpisodes,
        setBackup: (v) => item.originalEpisodes = v,
        setOrder: (v) => item.listOrder = v,
      );
      // refresh or switch episode
      if (!videoDetailController.plPlayerController.reverseFromFirst ||
          nextOrder.isShuffle) {
        updateIndex();
      } else {
        final episode = item.episodes!.first;
        if (episode.cid != videoDetailController.cid.value) {
          ugcIntroController.onChangeEpisode(episode);
        } else {
          updateIndex();
        }
      }
    } else {
      final nextOrder = videoDetail.listOrder.next;
      _applyListOrder(
        nextOrder: nextOrder,
        list: videoDetail.pages!,
        getList: () => videoDetail.pages,
        setList: (v) => videoDetail.pages = v,
        backup: videoDetail.originalPages,
        setBackup: (v) => videoDetail.originalPages = v,
        setOrder: (v) => videoDetail.listOrder = v,
      );
      if (!videoDetailController.plPlayerController.reverseFromFirst ||
          nextOrder.isShuffle) {
        updateIndex();
      } else {
        final episode = videoDetail.pages!.first;
        if (episode.cid != videoDetailController.cid.value) {
          ugcIntroController.onChangeEpisode(episode);
        } else {
          updateIndex();
        }
      }
    }
  }

  void _applyListOrder<T>({
    required ListOrder nextOrder,
    required List<T> list,
    required List<T>? Function() getList,
    required void Function(List<T>) setList,
    required List<T>? backup,
    required void Function(List<T>?) setBackup,
    required void Function(ListOrder) setOrder,
  }) {
    if (nextOrder.isShuffle) {
      // entering shuffle: backup then shuffle
      setBackup(List.of(list));
      list.shuffle();
    } else if (nextOrder.isDesc) {
      if (backup != null) {
        // shuffle → desc: restore backup then reverse
        setList(backup.reversed.toList());
        setBackup(null);
      } else {
        // asc → desc: reverse current
        setList(list.reversed.toList());
      }
    } else {
      // nextOrder == asc
      if (backup != null) {
        // shuffle → asc: restore backup
        setList(List.of(backup));
        setBackup(null);
      } else {
        // desc → asc: reverse current
        setList(list.reversed.toList());
      }
    }
    setOrder(nextOrder);
  }

  void showViewPoints() {
    if (isFullScreen || videoDetailController.showVideoSheet) {
      final child = ViewPointsPage(
        enableSlide: false,
        videoDetailController: videoDetailController,
        plPlayerController: plPlayerController,
      );
      showVideoBottomSheet(
        context,
        child: videoDetailController.plPlayerController.darkVideoPage
            ? Theme(data: theme, child: child)
            : child,
      );
    } else {
      videoDetailController.childKey.currentState?.showBottomSheet(
        constraints: const BoxConstraints(),
        (context) => ViewPointsPage(
          videoDetailController: videoDetailController,
          plPlayerController: plPlayerController,
        ),
      );
    }
  }

  void _onPopInvokedWithResult(bool didPop, result) {
    final returningToVideoPage =
        routeStackObserver.afterPop(observedPage) == RouteId.videoV;
    if (didPop && PlatformUtils.isAndroid) {
      // 参考上游逻辑：返回时立即强制清空 Auto-PiP 状态，切断系统自动进入的时机，防止误触
      plPlayerController?.disableAutoEnterPip();
    }
    if (didPop) {
      final bool wasRestoreInFlight = _pipRestoreInFlight;
      if (wasRestoreInFlight) {
        // 归位动画中途（返回展开或点击展开）立即再次返回：同步中止归位小窗并复位
        // 进入小窗标志，确保下方的 pauseOnPop 立即生效、不会残留旧小窗或误跳过清理。
        _pipRestoreInFlight = false;
        if (PipOverlayService.isCurrentOwner(videoDetailController)) {
          PipOverlayService.stopPip(MiniPlayerExit.cancelled);
        }
      }
      final manual = _manualPipRequested;
      _manualPipRequested = false;
      if (!wasRestoreInFlight) {
        _startInAppPipIfNeeded(fromPop: true, manual: manual);
      }
      // 消费 didPopNext else 分支设的重试标志（用户真的继续 pop 了）。
      // 立即调用通常足够（didPopNext 已同步关闭其他 PiP，playerInit 多半已完成）；
      // 若立即失败（rapid back press 时 playerInit 还在 await，playerStatus 不是 playing），
      // 延迟到下一帧再试一次，那时 playerInit 已完成、playerStatus=playing。
      if (_pipRetryPending) {
        final needDeferredRetry = !_isEnteringPipMode;
        _pipRetryPending = false;
        if (needDeferredRetry) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _startInAppPipIfNeeded(fromPop: true);
          });
        }
      }
    } else {
      // pop 被拦下，手动小窗的一次性豁免不能留给下一次普通返回
      _manualPipRequested = false;
    }
    videoDetailController.plPlayerController.onPopInvokedWithResult(
      didPop,
      close: () => finishRoute(context),
      // 当前页被 pop 掉，但下层仍是另一个视频页时，播放器单例的 owner
      // 会在 didPopNext 中切回可见页面；这里不能再由旧页面去 pause 共享播放器。
      pauseOnPop:
          videoDetailController.plPlayerController.isCloseAll ||
          (!_isEnteringPipMode && !returningToVideoPage),
    );
  }

  bool _shouldStartInAppPip({bool fromPop = false, bool manual = false}) {
    if (videoDetailController.plPlayerController.isCloseAll) return false;
    if (!manual && !Pref.enableInAppPip) {
      _logSponsorBlock('Reject PiP: in-app PiP is disabled in settings');
      return false;
    }
    if (PipOverlayService.isInPipMode) {
      _logSponsorBlock('Reject PiP: already in PiP mode');
      return false;
    }
    plPlayerController ??= videoDetailController.plPlayerController;
    final controller = plPlayerController;
    if (controller == null || controller.videoController == null) {
      _logSponsorBlock('Reject PiP: controller or videoController is null');
      return false;
    }
    if (controller.isDesktopPip || controller.isPipMode) {
      _logSponsorBlock(
        'Reject PiP: isDesktopPip=${controller.isDesktopPip}, isPipMode=${controller.isPipMode}',
      );
      return false;
    }
    if (controller.playerStatus != PlayerStatus.playing) {
      _logSponsorBlock('Reject PiP: video is paused');
      return false;
    }
    if (!videoDetailController.autoPlay) {
      _logSponsorBlock('Reject PiP: autoPlay is false');
      return false;
    }

    return routeStackObserver.allowsMiniPlayer(
      owner: observedPage,
      popping: fromPop,
      manual: manual,
    );
  }

  /// 三点菜单「应用内画中画」：不依赖设置开关，把当前视频临时收进小窗。
  /// 复用返回键收起路径（pop → _onPopInvokedWithResult → _startInAppPipIfNeeded），
  /// 只是提前把门禁条件凑齐：全屏的先退全屏、暂停的先续播、嵌套页先静默移除
  Future<void> _enterInAppPipManually() async {
    if (!mounted || _isEnteringPipMode || _manualPipRequested) {
      return;
    }
    plPlayerController ??= videoDetailController.plPlayerController;
    final controller = plPlayerController!;
    if (controller.isFullScreen.value) {
      // 全屏时返回键语义是"退出全屏"，页面本就不能被 pop；且直接 pop 会把
      // 播放器单例的 isFullScreen 留在 true、方向也不复位（resetScreenRotation
      // 只在 triggerFullScreen 内调用）。先退回半屏再走正常的收起流程
      await controller.triggerFullScreen(status: false);
      if (!mounted) {
        return;
      }
      // 横屏退出全屏会把设备转回竖屏，由 OS 异步完成；isPortrait 是 _canPopPage
      // 的一项，未等到就判定会被误拒。这里直接用待判定的条件本身当落定信号：
      // 竖屏视频退出全屏不转屏，isPortrait 已为 true，只等保底的一帧；
      // 方向本就未变时（如 fullScreenMode=.none 的横屏手机）等不到，超时后
      // 由下面的判定拒绝——这种形态本就不该 pop 本页
      await PipOverlayService.awaitLayoutSettled(() => _canPopPage);
      if (!mounted) {
        return;
      }
    }
    if (controller.videoController != null &&
        !controller.playerStatus.isPlaying) {
      // 手动进小窗是明确的播放意图；播完的从头播
      await controller.play(
        repeat: controller.playerStatus.isCompleted,
        userInitiated: true,
      );
      if (!mounted) {
        return;
      }
    }
    if (!_canPopPage || !_shouldStartInAppPip(manual: true)) {
      SmartDialog.showToast(tr('pages.video.view.showtoast_4e09a8c4'));
      return;
    }
    if (PipOverlayService.removeNestedVideoLikeRoutesBelow(context) > 0) {
      // 被移除的页面要到下一帧才卸载并归还各自的播放器计数；等它们落地再 pop，
      // 否则小窗按 X 关闭时计数未归零、播放器不会真正销毁
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) {
        return;
      }
    }
    _manualPipRequested = true;
    if (!finishRoute(context)) _manualPipRequested = false;
  }

  void _startInAppPipIfNeeded({bool fromPop = false, bool manual = false}) {
    if (!_shouldStartInAppPip(fromPop: fromPop, manual: manual)) {
      return;
    }

    // 设置标志，防止 didPushNext 清理 SponsorBlock 数据
    _showMiniPlayer(context, videoDetailController, _playerRect());
  }

  /// Overlay callbacks must not keep the departing page State alive.
  static void _showMiniPlayer(
    BuildContext context,
    VideoDetailController video,
    Rect? sourceRect,
  ) {
    final player = video.plPlayerController;
    PipOverlayService.startPip(
      plPlayerController: player,
      controller: video,
      context: context,
      sourceRect: sourceRect,
      videoPlayerBuilder: (_, w, h) => PipMiniVideoContent(
        plPlayerController: player,
        transition: PipOverlayService.transition,
        danmuWidget: player.pipNoDanmaku
            ? null
            : SignalBuilder(
                builder: (_) => PlDanmaku(
                  key: ValueKey(video.cid.value),
                  isPipMode: true,
                  cid: video.cid.value,
                  playerController: player,
                  isFullScreen: false,
                  isFileSource: video.isFileSource,
                  size: Size(w, h),
                ),
              ),
      ),
      onTapToReturn: () {
        final args = Map<String, dynamic>.from(video.args)
          ..addAll({
            'bvid': video.bvid,
            'aid': video.aid,
            'cid': video.cid.peek(),
            'videoType': video.videoType,
            'heroTag': video.heroTag,
            'epId': video.epId,
            'seasonId': video.seasonId,
            if (video.isFileSource) 'entry': video.entry,
            'progress': player.positionInMilliseconds,
            'fromPip': true,
          });
        nav.open(RouteId.videoV, arguments: args);
      },
    );
  }

  void _syncCurrentMediaSessionOnResume() {
    if (mediaSystem == null) {
      return;
    }

    if (videoDetailController.isFileSource) {
      localIntroController.onVideoDetailChange(videoDetailController.entry);
      return;
    }

    if (videoDetailController.isUgc) {
      mediaSystem?.controls.publish(
        introController.mediaOwner.videoTrack(
          ugcIntroController.videoDetail.value,
          videoDetailController.cid.value,
        ),
      );
      return;
    }

    pgcIntroController.queryVideoIntro();
  }

  CreatorVideoController? _creatorVideos;
  void onShowMemberPage(int mid) {
    final scaffold = videoDetailController.childKey.currentState;
    if (scaffold == null) return;
    final aid = videoDetailController.aid.toString();
    var creator = _creatorVideos;
    if (creator == null || creator.mid != mid || !creator.current) {
      creator?.dispose();
      creator = _creatorVideos = CreatorVideoController(mid: mid, aid: aid)
        ..start();
    }
    final controller = creator;
    final bvid = videoDetailController.bvid;
    scaffold.showBottomSheet(
      constraints: const BoxConstraints(),
      dragHeight: 100,
      (context) => HorizontalMemberPage(
        key: ObjectKey(controller),
        controller: controller,
        aid: aid,
        bvid: bvid,
        onSelect: (video) {
          if (!mounted ||
              bvid != videoDetailController.bvid ||
              !controller.current) {
            return;
          }
          ugcIntroController.onChangeEpisode(
            BaseEpisodeItem(
              bvid: video.bvid,
              cid: video.cid,
              cover: video.cover,
            ),
          );
        },
      ),
    );
  }
}
