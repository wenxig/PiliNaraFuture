import 'dart:async';
import 'dart:convert' show jsonDecode;
import 'dart:io';
import 'dart:math' show Random, min;
import 'dart:ui';

import 'package:collection/collection.dart';
import 'package:dio/dio.dart' show Options;
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart'
    show ExtendedNestedScrollViewState;
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/common/widgets/video_sheet.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/replies/application/start.dart';
import 'package:pilinarafuture/features/replies/presentation/video.dart';
import 'package:pilinarafuture/features/segments/application/drafts.dart';
import 'package:pilinarafuture/features/segments/application/preview.dart';
import 'package:pilinarafuture/features/subtitles/application/library.dart';
import 'package:pilinarafuture/features/subtitles/data/source.dart';
import 'package:pilinarafuture/features/watch_later/presentation/actions.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pbenum.dart'
    show PlaylistSource;
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart'
    show DanmakuElem;
import 'package:pilinarafuture/grpc/dm.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/http/sponsor_block.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/models/common/list_order.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_model.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models/common/video/video_decode_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_playback.dart';
import 'package:pilinarafuture/models_new/download/playback_meta.dart';
import 'package:pilinarafuture/models_new/media_list/media_list.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart'
    as ugc;
import 'package:pilinarafuture/models_new/video/video_pbp/data.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/data.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/subtitle.dart';
import 'package:pilinarafuture/models_new/video/video_stein_edgeinfo/data.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/ai_chat/controller.dart';
import 'package:pilinarafuture/pages/audio/view.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/pages/danmaku/mask/controller.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/pages/sponsor_block/block_mixin.dart';
import 'package:pilinarafuture/pages/video/download_panel/view.dart';
import 'package:pilinarafuture/pages/video/end_screen_state.dart';
import 'package:pilinarafuture/pages/video/first_frame.dart';
import 'package:pilinarafuture/pages/video/introduction/pgc/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/pages/video/medialist/view.dart';
import 'package:pilinarafuture/pages/video/note/view.dart';
import 'package:pilinarafuture/pages/video/post_panel/view.dart';
import 'package:pilinarafuture/pages/video/reply/controller.dart';
import 'package:pilinarafuture/pages/video/send_danmaku/view.dart';
import 'package:pilinarafuture/pages/video/widgets/header_control.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/data_source.dart';
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_layout.dart';
import 'package:pilinarafuture/plugin/pl_player/models/heart_beat_type.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_status.dart';
import 'package:pilinarafuture/plugin/pl_player/models/playback_resume.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    hide Subtitle;
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/services/pip_overlay_service.dart';
import 'package:pilinarafuture/services/playback_diagnostics.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';
import 'package:pilinarafuture/services/thread_ripper/thread_ripper_manager.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/connectivity_utils.dart';
import 'package:pilinarafuture/utils/danmaku_density_trend.dart';
import 'package:pilinarafuture/utils/extension/nested_scroll_ext.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

class VideoDetailController extends GetxController
    with GetTickerProviderStateMixin, BlockMixin {
  /// 路由传参
  VideoDetailController(
    this.args, {
    this.visitId,
    this._offline,
  });

  final DownloadLibraryService? _offline;
  DownloadLibraryService get offline =>
      _offline ??
      (throw StateError('Offline playback requires a download library.'));
  int? visitId;
  final Map args;
  late String bvid;
  late int aid;
  late final Signal<int> cid;
  int? epId;
  int? seasonId;
  int? pgcType;
  late final String heroTag;
  late final Signal<String> cover;

  // 视频类型 默认投稿视频
  late final VideoType videoType;
  @override
  late final isUgc = videoType == VideoType.ugc;
  VideoType? _actualVideoType;
  late final ugcIntroCtr = Get.find<UgcIntroController>(tag: heroTag);
  late final pgcIntroCtr = Get.find<PgcIntroController>(tag: heroTag);

  // 页面来源 稍后再看 收藏夹
  late bool isPlayAll;
  late SourceType sourceType;
  late BiliDownloadEntryInfo entry;
  @override
  late bool isFileSource;
  late ListOrder _listOrder = ListOrder.asc;
  ListOrder get listOrder => _listOrder;
  static final _random = Random();
  List<int> _shuffledPages = [];
  int _shufflePageIdx = 0;
  late final ListSignal<MediaListItemModel> mediaList = ListSignal(
    <MediaListItemModel>[],
  );
  late String watchLaterTitle;

  // 是否正在进入应用内小窗
  bool isEnteringPip = false;

  // 三点菜单「应用内画中画」的触发入口，由视频页 State 绑定：
  // 小窗流程依赖页面的路由生命周期（pop 收起），controller 自身无法发起
  VoidCallback? onRequestInAppPip;

  // 当前挂着本 controller 一组 GlobalKey（videoPlayerKey/childKey/scrollKey/
  // listKey/headerCtrKey）的视频页 State。同一 controller 被两个驻栈页面共用时
  // （同视频复用、fromPip 展开），非 owner 页不挂这些 key，避免离屏旧页重建时
  // 把 element 抢回去。页面在 initState/didPopNext 认领，dispose 时若仍持有则释放
  Object? pageOwner;

  /// 视频页能否被 pop：页面 popScope 的 canPop 与三点菜单小窗入口共用。
  /// 横屏模式下竖屏才可 pop（横屏由播放器自己接管返回）
  bool canPopPage({required bool isPortrait}) =>
      !plPlayerController.isFullScreen.value &&
      !plPlayerController.isDesktopPip &&
      (horizontalScreen || isPortrait);

  /// tabs相关配置
  late TabController tabCtr;

  // 请求返回的视频信息
  PlayUrlModel data = PlayUrlModel();
  final Signal<bool> videoState = signal(false);
  final firstFrame = FirstFrame();
  late final File? initialCoverFile = isFileSource
      ? File(path.join(entry.entryDirPath, MediaFiles.coverName))
      : null;

  /// 播放器配置 画质 音质 解码格式
  final Signal<VideoQuality?> currentVideoQa = Signal<VideoQuality?>(null);
  AudioQuality? currentAudioQa;
  late VideoDecodeFormatType currentDecodeFormats;

  // 是否开始自动播放 存在多p的情况下，第二p需要为true
  final Signal<bool> _autoPlay = signal(Pref.autoPlayEnable);

  bool _autoPlayNetworkChecked = false;

  final videoPlayerKey = GlobalKey();
  final childKey = GlobalKey<MiniScaffoldState>();

  PlPlayerController plPlayerController = PlPlayerController.getInstance()
    ..brightness.value = -1;
  bool get setSystemBrightness => plPlayerController.setSystemBrightness;
  bool get removeSafeArea => plPlayerController.removeSafeArea;
  double get uiScale => plPlayerController.uiScale;

  /// 上次 force 应用作者倍速的内容键（bvid-cid）；同集 reinits 不强制 setRate。
  String? _authorSpeedContentKey;

  late VideoItem firstVideo;
  String? videoUrl;
  String? audioUrl;
  Duration? defaultST;
  PlaybackResume _playbackResume = PlaybackResume();
  Future<LoadingState<PlayInfoData>>? _playInfoFuture;
  int? _playInfoMid;
  bool _initialProgressSelected = false;
  int _sourceRevision = 0;
  Duration? playedTime;
  bool _acceptingAudioSync = false;
  Duration? _pendingAudioSyncPosition;

  void syncPositionFromAudio(Duration position) {
    if (!_acceptingAudioSync) return;
    playedTime = position;
    _pendingAudioSyncPosition = position;
    _playbackResume.cancel();
  }

  Duration? consumePendingAudioSyncPosition() {
    _acceptingAudioSync = false;
    final pos = _pendingAudioSyncPosition;
    _pendingAudioSyncPosition = null;
    return pos;
  }

  String playedTimePos(bool hasParams) =>
      VideoUtils.playedTimePos(playedTime, hasParams);

  // 亮度
  double? brightness;

  int? _rotate = PlatformUtils.isDesktop ? 0 : null;
  int calcRotate(int value) => (_rotate! + value) % 360;
  set rotate(int value) {
    if (_rotate == value) return;
    final player = plPlayerController.videoPlayerController;
    if (player == null) return;
    _rotate = value;
    player.setProperty('video-rotate', _rotate.toString());
  }

  late final headerCtrKey = GlobalKey<TimeBatteryMixin>();

  // 预设的解码格式
  late List<VideoDecodeFormatType> preferCodecs = Pref.preferCodecs;

  late final bool _openComment =
      args.containsKey(rootRpIdKey) || args.containsKey(replyPreviewKey);

  bool get showReply => isFileSource
      ? false
      : isUgc
      ? _openComment || plPlayerController.showVideoReply
      : plPlayerController.showBangumiReply;

  // The discussion follows this playback session through overlay changes.
  // Restoring a page reuses the list, offset, filters and outstanding drafts.
  VideoReplyController? _replies;
  VideoReplyController? get replies => _replies;

  VideoReplyController bindDiscussion(VideoDiscussion source) {
    if (_resourcesDisposed) throw StateError('Closed playback session');
    return _replies ??= (VideoReplyController(
      source,
      startAt: ReplyStart.from(args),
    )..start());
  }

  final endScreen = EndScreenState();

  bool get showRelatedVideo =>
      isFileSource ? false : plPlayerController.showRelatedVideo;

  ScrollController? introScrollCtr;
  ScrollController get effectiveIntroScrollCtr =>
      introScrollCtr ??= ScrollController();

  PlayerStatus? playerStatus;

  late final scrollKey = GlobalKey<ExtendedNestedScrollViewState>();
  late final Signal<bool> isVertical;
  late final Signal<double> scrollRatio = signal(0.0);

  ScrollController? _scrollCtr;
  ScrollController get scrollCtr => _scrollCtr ??= ScrollController();

  late bool isExpanding = false;
  late bool isCollapsing = false;

  late double minVideoHeight;
  late double maxVideoHeight;
  late double videoHeight;
  late double animHeight;

  AnimationController? animController;
  AnimationController get animationController =>
      animController ??= (AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 200),
      )..addListener(_animListener));

  void refreshPage() {
    scrollKey.currentState?.refresh();
  }

  void _animListener() {
    if (animationController.isForwardOrCompleted) {
      _calcAnimHeight();
      refreshPage();
    }
  }

  void _calcAnimHeight() {
    if (isExpanding) {
      animHeight = clampDouble(
        videoHeight * animationController.value,
        kToolbarHeight,
        videoHeight,
      );
    } else if (isCollapsing) {
      animHeight = clampDouble(
        maxVideoHeight -
            (maxVideoHeight - minVideoHeight) * animationController.value,
        minVideoHeight,
        maxVideoHeight,
      );
    }
  }

  void animToTop() {
    scrollKey.currentState?.animToTop();
  }

  bool _needAnimOnDimensionChanged(bool isVertical) {
    if (isFullScreen) {
      if (PlatformUtils.isMobile) {
        plPlayerController.changeOrientation(isVertical: isVertical);
      }
      return false;
    }
    return true;
  }

  @pragma('vm:notify-debugger-on-exception')
  void _setVideoHeight() {
    try {
      var width = firstVideo.width;
      var height = firstVideo.height;
      if (width == null || height == null) {
        if (isUgc && !isFileSource) {
          final cid = this.cid.value;
          final part = ugcIntroCtr.videoDetail.value.pages?.firstWhereOrNull(
            (e) => e.cid == cid,
          );
          if (part != null) {
            final dimension = part.dimension!;
            width = dimension.width!;
            height = dimension.height!;
          } else {
            return;
          }
        } else {
          return;
        }
      }
      final isVertical = height > width;
      if (_scrollCtr?.hasClients != true) {
        videoHeight = isVertical ? maxVideoHeight : minVideoHeight;
        if (this.isVertical.value != isVertical) {
          this.isVertical.value = isVertical;
          _needAnimOnDimensionChanged(isVertical);
        }
        return;
      }
      if (this.isVertical.value != isVertical) {
        this.isVertical.value = isVertical;
        double videoHeight = isVertical ? maxVideoHeight : minVideoHeight;
        if (this.videoHeight != videoHeight) {
          if (videoHeight > this.videoHeight) {
            // current minVideoHeight
            if (_needAnimOnDimensionChanged(isVertical)) {
              isExpanding = true;
              animationController.forward(
                from: (minVideoHeight - scrollCtr.offset) / maxVideoHeight,
              );
            }
            this.videoHeight = maxVideoHeight;
          } else {
            // current maxVideoHeight
            final currentHeight = (maxVideoHeight - scrollCtr.offset)
                .toPrecision(2);
            double minVideoHeightPrecise = minVideoHeight.toPrecision(2);
            if (currentHeight == minVideoHeightPrecise) {
              this.videoHeight = minVideoHeight;
              if (_needAnimOnDimensionChanged(isVertical)) {
                isExpanding = true;
                animationController.forward(from: 1);
              }
            } else if (currentHeight < minVideoHeightPrecise) {
              // expand
              if (_needAnimOnDimensionChanged(isVertical)) {
                isExpanding = true;
                animationController.forward(
                  from: currentHeight / minVideoHeight,
                );
              }
              this.videoHeight = minVideoHeight;
            } else {
              // collapse
              if (_needAnimOnDimensionChanged(isVertical)) {
                isCollapsing = true;
                animationController.forward(
                  from: scrollCtr.offset / (maxVideoHeight - minVideoHeight),
                );
              }
              this.videoHeight = minVideoHeight;
            }
          }
        }
      } else {
        if (scrollCtr.offset != 0) {
          isExpanding = true;
          animationController.forward(from: 1 - scrollCtr.offset / videoHeight);
        }
      }
    } catch (_) {}
  }

  final isLoginVideo = activeAccounts.get(AccountType.video).isLogin;

  late final watchProgress = localBoxes.watchProgress;
  void cacheLocalProgress() {
    final libraryService = offline;
    if (plPlayerController.playerStatus.isCompleted) {
      unawaited(watchProgress.put(cid.value.toString(), entry.totalTimeMilli));
      unawaited(libraryService.clearLastLocalPlayedIfCid(cid.value));
    } else if (playedTime case final playedTime?) {
      final progressMs = playedTime.inMilliseconds;
      unawaited(watchProgress.put(cid.value.toString(), progressMs));
      unawaited(
        libraryService.updateLastLocalPlayed(
          entry: entry,
          progressMs: progressMs,
          playContext:
              DownloadVideoPlayContext.fromArguments(args) ??
              const DownloadVideoPlayContext.all(),
        ),
      );
    }
  }

  void _initLocalSkipIfNeeded() {
    if (plPlayerController.enableBlock) {
      resetBlock();
      if (entry.segments case final list? when list.isNotEmpty) {
        final isPgc = entry.ep != null;
        if (isPgc
            ? plPlayerController.enablePgcSkip
            : plPlayerController.enableSponsorBlock) {
          handleSBData(list, useBlockConfig: !isPgc, isBlockSource: !isPgc);
        }
      }
    }
  }

  void initFileSource(BiliDownloadEntryInfo entry) {
    this.entry = entry;
    // block
    _initLocalSkipIfNeeded();
    // viewPoint
    if (plPlayerController.showViewPoints) {
      final viewPoints = entry.viewPoints;
      if (viewPoints != null && viewPoints.isNotEmpty) {
        try {
          final duration = (entry.totalTimeMilli / 1000);
          viewPointList.value = viewPoints
              .where((e) => e.type == 2 && e.to != null && duration > 0)
              .map((e) => e.toSegment(duration))
              .toList();
        } catch (_) {
          if (kDebugMode) rethrow;
        }
      }
    }
    // volume
    volume = entry.volume;
    firstVideo = VideoItem(
      id: entry.preferedVideoQuality,
      quality: VideoQuality.fromCode(entry.preferedVideoQuality),
      width: entry.ep?.width ?? entry.pageData?.width ?? 1,
      height: entry.ep?.height ?? entry.pageData?.height ?? 1,
    );
    if (watchProgress.get(cid.value.toString()) case final int progress?) {
      if (progress <= 0 || progress >= entry.totalTimeMilli - 400) {
        defaultST = null;
      } else {
        defaultST = Duration(milliseconds: progress);
      }
    } else {
      defaultST = null;
    }
    data = PlayUrlModel(timeLength: entry.totalTimeMilli);
    _setVideoHeight();
  }

  /// 注册全屏画质切换回调。
  /// 必须在 onInit 和 didPopNext 中调用，因为 PlPlayerController 是单例，
  /// 新视频页面的 onInit 会覆盖回调为新 controller 的闭包，返回后需重新注册。
  void setupFullScreenQualitySwitch() {
    plPlayerController.onFullScreenChanged = (bool fs) async {
      if (!fs || plPlayerController.isLive) return;
      if (isQuerying) return;
      PlayUrlModel data;
      try {
        data = this.data;
      } catch (_) {
        return;
      }
      if (data.dash == null) return;
      final halfScreenQa = Pref.defaultVideoQaHalfScreen;
      if (halfScreenQa == null) return;
      final isWiFi = await ConnectivityUtils.isWiFi;
      final fsQa = isWiFi ? Pref.defaultVideoQa : Pref.defaultVideoQaCellular;
      // 半屏 → 全屏与播放初始化的选档共用同一套规则（含画质屏蔽）
      final targetQa = data.findAvailableVideoQuality(
        fsQa,
        blockedQualities: Pref.blockedVideoQualities,
      );
      // 只升不降：目标 ≤ 当前则跳过切换，保留（可能是手动选择的）当前画质，
      // 避免进全屏降档重载闪屏。半屏/全屏预设回落到同一可用画质时也走此分支。
      final curQa = currentVideoQa.value?.code;
      if (curQa != null && targetQa <= curQa) {
        plPlayerController.cacheVideoQa = curQa;
        return;
      }
      plPlayerController.cacheVideoQa = targetQa;
      currentVideoQa.value = VideoQuality.fromCode(targetQa);
      updatePlayer();
    };
  }

  /// 播放器内手动切换画质的持久化路由：在哪个场景改就写哪个场景的设置
  /// （docs/adr/0002）。桌面端无半屏/蜂窝概念，固定写全屏默认画质；
  /// 半屏为「跟随」时与全屏同值，写当前网络的全屏画质。
  Future<void> persistVideoQa(int quality) async {
    if (plPlayerController.tempPlayerConf) {
      return;
    }
    final StoredKey<int> key;
    if (!PlatformUtils.isMobile) {
      key = K.defaultVideoQa;
    } else if (!plPlayerController.isFullScreen.value &&
        Pref.defaultVideoQaHalfScreen != null) {
      key = K.defaultVideoQaHalfScreen;
    } else {
      key = await ConnectivityUtils.isWiFi
          ? K.defaultVideoQa
          : K.defaultVideoQaCellular;
    }
    await prefs.write(key.to(quality));
  }

  late final PlayerInitCallback _needsPlayerInitCallback =
      _handleNeedsPlayerInit;

  Future<void> _handleNeedsPlayerInit() async {
    if (!_ownsPlayback) return;
    if (plPlayerController.isCurrentVideoSource(bvid: bvid, cid: cid.value)) {
      playedTime = plPlayerController.videoPlayerController?.state.position;
    }
    await playerInit();
  }

  /// 绑定或恢复播放器单例的重初始化兜底回调（供自动只听第三层恢复使用）。
  /// PlPlayerController 为全局单例，需在 onInit、从小窗恢复及 didPopNext 时重绑。
  void bindNeedsPlayerInit() {
    plPlayerController.onNeedsPlayerInit = _needsPlayerInitCallback;
  }

  void _unbindNeedsPlayerInitIfOwned() {
    if (identical(
      plPlayerController.onNeedsPlayerInit,
      _needsPlayerInitCallback,
    )) {
      plPlayerController.onNeedsPlayerInit = null;
    }
  }

  @override
  void onInit() {
    super.onInit();
    bindNeedsPlayerInit();

    // 开启新视频时，如果存在前代播放器的应用内小窗，则按播放上下文决定是否重置旧状态
    // 避免不同视频/分P之间 SponsorBlock 片段状态污染，同时保留同上下文无缝恢复能力
    if (PipOverlayService.isInPipMode) {
      if (kDebugMode) {
        debugPrint(
          '[VideoDetailController] Active PiP detected, closing before new video initialization with context-aware reset',
        );
      }
      PipOverlayService.stopPip(
        immediate: true,
        targetContextKey: PipOverlayService.contextKeyFromArgs(args),
      );
      // 同步清理旧视频的 SponsorBlock 状态，避免污染新视频
      // 不能放在 stopPip 里异步执行，否则会与新视频初始化竞态
      resetBlock();
    }

    videoType = args['videoType'];
    if (videoType == VideoType.pgc) {
      if (!isLoginVideo) {
        _actualVideoType = VideoType.ugc;
      }
    }

    bvid = args['bvid'];
    aid = args['aid'];
    cid = Signal<int>(args['cid']);
    epId = args['epId'];
    seasonId = args['seasonId'];
    pgcType = args['pgcType'];
    heroTag = args['heroTag'];
    cover = Signal<String>(args['cover'] ?? '');
    isVertical = Signal<bool>(args['isVertical'] ?? false);

    sourceType = args['sourceType'] ?? SourceType.normal;
    isFileSource = sourceType == SourceType.file;
    isPlayAll = sourceType != SourceType.normal && !isFileSource;
    if (isFileSource) {
      initFileSource(args['entry']);
    } else if (isPlayAll) {
      watchLaterTitle = args['favTitle'];
      _listOrder = args['desc'] == true ? ListOrder.desc : ListOrder.asc;
      getMediaList();
    }

    tabCtr = TabController(
      length: 2,
      vsync: this,
      initialIndex: Pref.defaultShowComment || _openComment ? 1 : 0,
    );

    // 进入全屏时切换到全屏默认画质
    if (PlatformUtils.isMobile) {
      setupFullScreenQualitySwitch();
    }
  }

  Future<void> getMediaList({
    bool isReverse = false,
    bool isLoadPrevious = false,
    int? pn,
  }) async {
    final count = args['count'];
    if (!isReverse && !isLoadPrevious) {
      if (_listOrder.isShuffle && pn == null) {
        // shuffle mode load-more: use next page from shuffled sequence
        pn = _nextShufflePage();
        if (pn == null) return;
      } else if (count != null && mediaList.length >= count) {
        return;
      }
    }
    final isShufflePn = pn != null;
    final res = await UserHttp.getMediaList(
      type: args['mediaType'] ?? sourceType.mediaType,
      bizId: args['mediaId'] ?? -1,
      ps: 20,
      direction: isLoadPrevious ? true : false,
      pn: pn,
      oid: isShufflePn
          ? null
          : isReverse
          ? null
          : mediaList.isEmpty
          ? args['isContinuePlaying'] == true
                ? args['oid']
                : null
          : isLoadPrevious
          ? mediaList.first.aid
          : mediaList.last.aid,
      otype: isShufflePn
          ? null
          : isReverse
          ? null
          : mediaList.isEmpty
          ? null
          : isLoadPrevious
          ? mediaList.first.type
          : mediaList.last.type,
      desc: _listOrder.isDesc,
      sortField: args['sortField'] ?? 1,
      withCurrent: mediaList.isEmpty && args['isContinuePlaying'] == true
          ? true
          : false,
    );
    if (res case Success(:final response)) {
      if (response.mediaList.isNotEmpty) {
        if (isReverse) {
          mediaList.value = response.mediaList;
          if (_listOrder.isShuffle) {
            mediaList.shuffle();
          }
          for (final item in mediaList) {
            if (item.cid != null) {
              try {
                ugcIntroCtr.onChangeEpisode(item);
              } catch (_) {}
              break;
            }
          }
        } else if (isLoadPrevious) {
          mediaList.insertAll(0, response.mediaList);
        } else if (_listOrder.isShuffle) {
          _shuffleInsert(response.mediaList);
        } else {
          mediaList.addAll(response.mediaList);
        }
      }
    } else {
      res.toast();
    }
  }

  void _shuffleInsert(List<MediaListItemModel> newItems) {
    if (newItems.isEmpty) return;
    final currentIdx = mediaList.indexWhere((e) => e.bvid == bvid);
    final insertStart = currentIdx < 0 ? 0 : currentIdx + 1;
    // Positions: insertStart..mediaList.length (inclusive, "append" is valid)
    final available = mediaList.length - insertStart + 1;
    final pickCount = newItems.length.clamp(0, available);
    final range = List.generate(available, (i) => insertStart + i);
    // Fisher-Yates partial shuffle for unique positions
    for (int i = 0; i < pickCount; i++) {
      final j = i + _random.nextInt(range.length - i);
      final temp = range[i];
      range[i] = range[j];
      range[j] = temp;
    }
    final positions = range.sublist(0, pickCount)..sort();
    // Insert back-to-front to preserve earlier indices
    for (int i = pickCount - 1; i >= 0; i--) {
      mediaList.insert(positions[i], newItems[i]);
    }
  }

  void _initShufflePages() {
    final count = args['count'];
    if (count == null || count <= 0) {
      _shuffledPages = [1];
      _shufflePageIdx = 0;
      return;
    }
    final totalPages = (count / 20).ceil();
    _shuffledPages = List.generate(totalPages, (i) => i + 1);
    _shuffledPages.shuffle(_random);
    // Ensure first page has enough items to trigger load-more
    final firstPageLastItem = count - (totalPages - 1) * 20;
    if (_shuffledPages[0] == totalPages && firstPageLastItem < 2) {
      for (int i = 1; i < _shuffledPages.length; i++) {
        if (_shuffledPages[i] != totalPages) {
          final temp = _shuffledPages[0];
          _shuffledPages[0] = _shuffledPages[i];
          _shuffledPages[i] = temp;
          break;
        }
      }
    }
    _shufflePageIdx = 0;
  }

  int? _nextShufflePage() {
    if (_shufflePageIdx >= _shuffledPages.length) return null;
    return _shuffledPages[_shufflePageIdx++];
  }

  // 稍后再看面板展开
  void showMediaListPanel(BuildContext context) {
    if (mediaList.isNotEmpty) {
      Widget panel() => MediaListPanel(
        mediaList: mediaList,
        onChangeEpisode: (episode, {bool manual = false}) async {
          try {
            return await ugcIntroCtr.onChangeEpisode(episode, manual: manual);
          } catch (_) {}
          return false;
        },
        panelTitle: watchLaterTitle,
        bvid: bvid,
        count: args['count'],
        loadMoreMedia: getMediaList,
        listOrder: _listOrder,
        onReverse: () {
          _listOrder = _listOrder.next;
          if (_listOrder.isShuffle) {
            _initShufflePages();
            final pn = _nextShufflePage();
            getMediaList(isReverse: true, pn: pn);
          } else {
            _shuffledPages = [];
            _shufflePageIdx = 0;
            getMediaList(isReverse: true);
          }
        },
        loadPrevious: args['isContinuePlaying'] == true
            ? () => getMediaList(isLoadPrevious: true)
            : null,
        onDelete:
            sourceType == SourceType.watchLater ||
                (sourceType == SourceType.fav && args['isOwner'] == true)
            ? (item, index) async {
                if (sourceType == SourceType.watchLater) {
                  final res = await removeFromWatchLater(aids: item.aid!);
                  if (res.isSuccess) {
                    mediaList.removeAt(index);
                  }
                } else {
                  final res = await FavHttp.favVideo(
                    resources: '${item.aid}:${item.type}',
                    delIds: '${args['mediaId']}',
                  );
                  if (res.isSuccess) {
                    mediaList.removeAt(index);
                    SmartDialog.showToast(
                      tr('pages.video.controller.showtoast_dca60869'),
                    );
                  } else {
                    res.toast();
                  }
                }
              }
            : null,
      );
      if (plPlayerController.isFullScreen.value || showVideoSheet) {
        showVideoBottomSheet(
          context,
          child: plPlayerController.darkVideoPage
              ? Theme(data: appTheme.darkTheme, child: panel())
              : panel(),
        );
      } else {
        childKey.currentState?.showBottomSheet(
          constraints: const BoxConstraints(),
          (context) => panel(),
        );
      }
    } else {
      getMediaList();
    }
  }

  bool isPortrait = true;

  bool get horizontalScreen => plPlayerController.horizontalScreen;

  bool get showVideoSheet =>
      (!horizontalScreen && !isPortrait) || plPlayerController.isDesktopPip;

  @override
  late final Signal<String> videoLabel = signal('');
  @override
  int? get timeLength => data.timeLength;
  @override
  BlockConfigMixin get blockConfig => plPlayerController;
  @override
  Player? get player => plPlayerController.videoPlayerController;
  @override
  bool get isFullScreen => plPlayerController.isFullScreen.value;
  @override
  bool get autoPlay => _autoPlay.value;
  set autoPlay(bool value) => _autoPlay.value = value;
  @override
  bool get preInitPlayer => plPlayerController.preInitPlayer;
  @override
  int get currPosInMilliseconds =>
      defaultST?.inMilliseconds ?? plPlayerController.positionInMilliseconds;
  @override
  Future<void> seekTo(Duration duration, {bool userInitiated = true}) =>
      plPlayerController.seekTo(duration, userInitiated: userInitiated);

  @override
  bool get canAutoSkip =>
      !plPlayerController.processing && !_playbackResume.hasUserTarget;

  @override
  Widget buildItem(Object item, Animation<double> animation) {
    final theme = appTheme.theme;
    return Align(
      alignment: Alignment.centerLeft,
      child: SlideTransition(
        position: animation.drive(
          Tween<Offset>(begin: const Offset(-1.0, 0.0), end: Offset.zero),
        ),
        child: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: GestureDetector(
            onHorizontalDragUpdate: (DragUpdateDetails details) {
              if (details.delta.dx < 0) {
                onRemoveItem(listData.indexOf(item), item);
              }
            },
            child: SearchText(
              bgColor: theme.colorScheme.secondaryContainer.withValues(
                alpha: 0.8,
              ),
              textColor: theme.colorScheme.onSecondaryContainer,
              padding: const .symmetric(horizontal: 8, vertical: 4),
              fontSize: 14,
              text: item is SegmentModel
                  ? tr('pages.video.controller.text_866e3fc6', [
                      item.segmentType.shortTitle,
                    ])
                  : tr('pages.video.controller.text_4bb47429', [
                      (item as int) + 1,
                    ]),
              onTap: (_) {
                if (item is int) {
                  try {
                    final part = ugcIntroCtr.videoDetail.value.pages![item];
                    ugcIntroCtr.onChangeEpisode(part);
                    SmartDialog.showToast(
                      tr('pages.video.controller.showtoast_4d32954f', [
                        item + 1,
                      ]),
                    );
                  } catch (e) {
                    if (kDebugMode) debugPrint('$e');
                    SmartDialog.showToast(
                      tr('pages.video.controller.showtoast_eda742d0'),
                    );
                  }
                  onRemoveItem(listData.indexOf(item), item);
                } else if (item is SegmentModel) {
                  onSkip(item);
                  onRemoveItem(listData.indexOf(item), item);
                }
              },
            ),
          ),
        ),
      ),
    );
  }

  ({int mode, int fontSize, Color color})? dmConfig;
  String? savedDanmaku;

  /// 发送弹幕
  Future<void> showShootDanmakuSheet() async {
    if (plPlayerController.dmState.contains(cid.value)) {
      SmartDialog.showToast(tr('pages.video.controller.showtoast_cfc8122c'));
      return;
    }
    final isPlaying =
        _autoPlay.value && plPlayerController.playerStatus.isPlaying;
    if (isPlaying) {
      await plPlayerController.pause();
    }
    await Get.key.currentState!.push(
      PublishRoute(
        pageBuilder: (buildContext, animation, secondaryAnimation) {
          final child = SendDanmakuPanel(
            cid: cid.value,
            bvid: bvid,
            progress: plPlayerController.positionInMilliseconds,
            initialValue: savedDanmaku,
            onSave: (danmaku) => savedDanmaku = danmaku,
            onSuccess: (danmakuModel) {
              savedDanmaku = null;
              plPlayerController.danmakuController?.addDanmaku(danmakuModel);
            },
            dmConfig: dmConfig,
            onSaveDmConfig: (dmConfig) => this.dmConfig = dmConfig,
          );
          if (plPlayerController.darkVideoPage) {
            return Theme(data: appTheme.darkTheme, child: child);
          }
          return child;
        },
      ),
    );
    if (isPlaying) {
      plPlayerController.play();
    }
  }

  /// 播放器手动画质菜单使用：接口声明的画质列表中剔除用户屏蔽的档位，
  /// 底部控制栏弹窗与全屏「选择画质」共用
  List<FormatItem> get selectableVideoFormats {
    final formats = data.supportFormats;
    if (formats == null) return const [];
    final blocked = Pref.blockedVideoQualities;
    if (blocked.isEmpty) return formats;
    return formats.where((e) => !blocked.contains(e.quality)).toList();
  }

  VideoItem findVideoByQa(int qa, {bool setCodecs = false}) {
    /// 根据currentVideoQa和currentDecodeFormats 重新设置videoUrl
    final allVideos = data.dash!.video!;
    final videoList = allVideos.where((i) => i.id == qa).toList();

    if (videoList.isEmpty) {
      // 目标画质没有对应流：兜底跳过被屏蔽的画质，全被屏蔽时才退回首个流
      final fallback = data.fallbackVideo(
        blockedQualities: Pref.blockedVideoQualities,
      );
      currentVideoQa.value = VideoQuality.fromCode(fallback.id);
      return fallback;
    }

    final currentCodes = currentDecodeFormats.codes;
    VideoItem? bestVideo;
    int bestIndex = preferCodecs.length;
    for (final video in videoList) {
      final codecs = video.codecs!;
      if (currentCodes.any(codecs.startsWith)) {
        return video;
      }
      for (int i = 0; i < bestIndex; i++) {
        if (preferCodecs[i].codes.any(codecs.startsWith)) {
          bestIndex = i;
          bestVideo = video;
          break;
        }
      }
    }

    if (setCodecs) {
      if (bestIndex < preferCodecs.length) {
        currentDecodeFormats = preferCodecs[bestIndex];
      } else {
        currentDecodeFormats = VideoDecodeFormatType.fromString(
          videoList.first.codecs!,
        );
      }
    }

    return bestVideo ?? videoList.first;
  }

  /// 更新画质、音质
  void updatePlayer() {
    final currentVideoQa = this.currentVideoQa.value;
    if (currentVideoQa == null) return;
    if (!_ownsPlayback) return;
    _autoPlay.value = true;
    if (plPlayerController.isCurrentVideoSource(bvid: bvid, cid: cid.value)) {
      playedTime = plPlayerController.videoPlayerController?.state.position;
    }
    plPlayerController
      ..isBuffering.value = false
      ..buffered.value = 0;

    firstVideo = findVideoByQa(currentVideoQa.code, setCodecs: true);
    videoUrl = VideoUtils.getCdnUrl(
      firstVideo.playUrls,
      isBangumi: !isUgc,
      useThreadRipper: true,
      mimeType: firstVideo.mimeType,
      bandWidth: firstVideo.bandWidth,
      indexEnd: ThreadRipperManager.indexRangeEnd(firstVideo.segmentBase),
    );

    /// 根据currentAudioQa 重新设置audioUrl
    if (currentAudioQa != null) {
      final firstAudio = data.dash!.audio!.firstWhere(
        (i) => i.id == currentAudioQa!.code,
        orElse: () => data.dash!.audio!.first,
      );
      audioUrl = VideoUtils.getCdnUrl(
        firstAudio.playUrls,
        isBangumi: !isUgc,
        isAudio: true,
        useThreadRipper: true,
        mimeType: firstAudio.mimeType,
        bandWidth: firstAudio.bandWidth,
        indexEnd: ThreadRipperManager.indexRangeEnd(firstAudio.segmentBase),
      );
    }

    playerInit();
  }

  Future<void>? initPlayerIfNeeded(bool autoFullScreenFlag) {
    if (_autoPlay.value ||
        (plPlayerController.preInitPlayer && !plPlayerController.processing) &&
            (isFileSource
                ? true
                : videoPlayerKey.currentState?.mounted == true)) {
      return playerInit(
        autoFullScreenFlag: autoFullScreenFlag && _autoPlay.value,
      );
    }
    return null;
  }

  List<({String video, String? audio})> _pgcBackupSources() {
    if ((_actualVideoType ?? videoType) != VideoType.pgc ||
        data.dash?.video?.isNotEmpty != true) {
      return const [];
    }

    final audio = data.dash?.audio?.firstWhereOrNull(
      (item) => item.id == currentAudioQa?.code,
    );
    final audioCandidates = {
      if (audioUrl case final url? when url.isNotEmpty) url,
      ...?audio?.playUrls,
    };
    final backups = <({String video, String? audio})>{};
    for (final video in {videoUrl!, ...firstVideo.playUrls}) {
      final videoHost = Uri.tryParse(video)?.host;
      final matchedAudio = audioCandidates.firstWhereOrNull(
        (url) => Uri.tryParse(url)?.host == videoHost,
      );
      final candidate = (video: video, audio: matchedAudio ?? audioUrl);
      if (candidate != (video: videoUrl!, audio: audioUrl)) {
        backups.add(candidate);
      }
    }
    for (final audio in audioCandidates) {
      if (audio != audioUrl) backups.add((video: videoUrl!, audio: audio));
    }
    return backups.toList();
  }

  Future<void> playerInit({
    bool? autoplay,
    bool autoFullScreenFlag = false,
  }) async {
    if (!_ownsPlayback) return;
    if (!isFileSource && (videoUrl == null || audioUrl == null)) {
      if (autoplay != null) _autoPlay.value = autoplay;
      await queryVideoUrl(autoFullScreenFlag: autoFullScreenFlag);
      return;
    }
    final revision = _sourceRevision;

    // 如果播放器单例已被外部销毁（例如在二级页面关闭了小窗），重新获取一个新实例
    if (plPlayerController.videoPlayerController == null) {
      plPlayerController = PlPlayerController.ensureInstance();
    }
    if (isFileSource) {
      await _loadLocalPlaybackMeta();
    }
    if (!_ownsPlayback || revision != _sourceRevision) return;
    final seek =
        _playbackResume.pendingTarget ??
        defaultST ??
        playedTime ??
        getFirstSegment();
    defaultST = null;

    cancelBlockListener();
    await plPlayerController.setDataSource(
      isFileSource
          ? FileSource(
              dir: args['dirPath'],
              typeTag: entry.typeTag!,
              isMp4: entry.mediaType == 1,
              hasDashAudio: entry.hasDashAudio,
            )
          : NetworkSource(
              videoSource: videoUrl!,
              audioSource: audioUrl,
              backups: _pgcBackupSources(),
            ),
      seekTo: seek,
      playbackResume: _playbackResume,
      duration: data.timeLength == null
          ? null
          : Duration(milliseconds: data.timeLength!),
      isVertical: isVertical.value,
      aid: aid,
      bvid: bvid,
      cid: cid.value,
      autoplay: autoplay ?? _autoPlay.value,
      epid: isUgc ? null : epId,
      seasonId: isUgc ? null : seasonId,
      pgcType: isUgc ? null : pgcType,
      videoType: videoType,
      onInit: () {
        if (!_ownsPlayback || revision != _sourceRevision) return;
        videoState.value = true;
        final output = plPlayerController.videoController;
        if (output != null && !firstFrame.value) {
          firstFrame.watch(
            rendered: output.waitUntilFirstFrameRendered,
            output: Listenable.merge([output.id, output.rect]),
            sizes: output.player.stream.size,
            hasPicture: () {
              if (!_ownsPlayback || revision != _sourceRevision) return false;
              if (kIsWeb) return true;
              final rect = output.rect.value;
              final state = output.player.state;
              return output.id.value != null &&
                  rect != null &&
                  rect.width > 1 &&
                  rect.height > 1 &&
                  state.width > 0 &&
                  state.height > 0;
            },
          );
        }
        setSubtitle(vttSubtitlesIndex.value);
      },
      width: firstVideo.width,
      height: firstVideo.height,
      volume: volume,
      autoFullScreenFlag: autoFullScreenFlag,
      rotate: _rotate,
    );

    // 检查 controller 是否已关闭，如果已关闭则跳过后续的资源加载操作
    // （播放信息、弹幕趋势、SponsorBlock 等），避免已销毁的 controller
    // 触发不必要的异步操作和 UI 更新
    if (!_ownsPlayback || revision != _sourceRevision) {
      if (kDebugMode) {
        debugPrint(
          '[VideoDetail] playerInit: controller is closed, skipping resource loading',
        );
      }
      return;
    }

    if (plPlayerController.enableBlock) {
      initSkip();
    }
    if (plPlayerController.showDmChart &&
        (dmTrend.value == null || (isFileSource && dmTrend.value is Failure))) {
      unawaited(_getDmTrend());
    }
    if (!isFileSource) {
      if (vttSubtitlesIndex.value == -1) {
        _queryPlayInfo();
      }

      if ((Pref.enableDmCount ||
              (plPlayerController.usesFullscreenLayout &&
                  plPlayerController.fullscreenLayout.value.shows(
                    PlayerLayoutControl.dmCount,
                  ))) &&
          dmCount.value == null) {
        _getDmCount();
      }
    } else {
      if (vttSubtitlesIndex.value == -1) {
        unawaited(_loadFileSubtitles());
      }
    }

    // 切集 / 开播：UGC 仅在 bvid/cid 变化时 force 重套；同集 reinits（画质/音轨/didPopNext）只更基准
    if (isUgc) {
      try {
        final mid = Get.find<UgcIntroController>(tag: heroTag)
            .videoDetail
            .value
            .owner
            ?.mid;
        final contentKey = '$bvid-${cid.value}';
        final contentChanged = _authorSpeedContentKey != contentKey;
        _authorSpeedContentKey = contentKey;
        await plPlayerController.applyAuthorDefaultSpeed(
          mid,
          force: contentChanged,
        );
      } catch (_) {
        // intro 尚未就绪时忽略；queryVideoIntro 成功后会再套一次
      }
    } else {
      plPlayerController.resetAuthorDefaultSpeedToGlobal(force: false);
    }
  }

  bool isQuerying = false;

  bool get _ownsPlayback =>
      (!isClosed || isEnteringPip) &&
      PlPlayerController.playOwner?.tag == heroTag;

  String? _lastQueryBvid;
  int? _lastQueryCid;

  final languages = Signal<List<LanguageItem>?>(null);
  final currLang = Signal<String?>(null);
  void setLanguage(String language) {
    if (currLang.value == language) return;
    if (!isLoginVideo) {
      SmartDialog.showToast(tr('pages.video.controller.showtoast_14a2c5dc'));
      return;
    }
    currLang.value = language;
    queryVideoUrl(fromReset: true);
  }

  Future<LoadingState<PlayUrlModel>> _getVideoUrl(int quality) => observeLoad(
    Operation.playUrl,
    () => VideoHttp.videoUrl(
      cid: cid.value,
      bvid: bvid,
      qn: quality,
      epid: epId,
      seasonId: seasonId,
      tryLook: plPlayerController.tryLook,
      videoType: _actualVideoType ?? videoType,
      language: currLang.value,
      voiceBalance: true,
    ),
  );

  Future<void> _supplementVideoQualities(PlayUrlModel data) async {
    final quality = data.missingVideoQualityBelowHighest;
    if (quality == -1) return;
    final result = await _getVideoUrl(quality);
    if (result case Success(:final response)) {
      data.dash!.video!.merge(response.dash?.video);
    }
  }

  Volume? volume;

  // 视频链接
  /// TODO: merge [DownloadHttp.getVideoUrl].
  Future<void> queryVideoUrl({
    bool fromReset = false,
    bool reinitializePlayer = true,
    bool autoFullScreenFlag = false,
  }) async {
    RouteRestoreService.instance.updateVideo(
      visitId,
      {...args, 'isVertical': isVertical.value},
      aid: aid,
      cid: cid.value,
      epId: epId,
    );
    if (isFileSource) {
      return initPlayerIfNeeded(autoFullScreenFlag);
    }
    if (isQuerying) {
      return;
    }
    isQuerying = true;
    final revision = _sourceRevision;
    try {
      if (_lastQueryBvid != bvid || _lastQueryCid != cid.value) {
        // 跨视频/分P时重置画质缓存，确保根据半屏/全屏设置重新选择默认画质。
        // resetTempSettings 在 setDataSource 中执行（HTTP 请求之后），
        // 此处提前重置使得 cacheVideoQa == null 分支能正确初始化。
        if (PlatformUtils.isMobile || PlatformUtils.isLinux) {
          plPlayerController.cacheVideoQa = null;
        }
        _lastQueryBvid = bvid;
        _lastQueryCid = cid.value;
      }
      await _queryVideoUrl(fromReset, autoFullScreenFlag, reinitializePlayer);
    } finally {
      if (revision == _sourceRevision) isQuerying = false;
    }
  }

  @pragma('vm:prefer-inline')
  Future<void> _queryVideoUrl(
    bool fromReset,
    bool autoFullScreenFlag,
    bool reinitializePlayer,
  ) async {
    final revision = _sourceRevision;
    final requestedBvid = bvid;
    final requestedCid = cid.value;
    final recordingMid = activeAccounts.get(AccountType.heartbeat).mid;
    final videoMid = activeAccounts.get(AccountType.video).mid;
    bool isCurrent() =>
        _ownsPlayback &&
        revision == _sourceRevision &&
        requestedBvid == bvid &&
        requestedCid == cid.value &&
        recordingMid == activeAccounts.get(AccountType.heartbeat).mid &&
        videoMid == activeAccounts.get(AccountType.video).mid;
    bool? netIsWiFi;
    if (!_autoPlayNetworkChecked) {
      _autoPlayNetworkChecked = true;
      if (PlatformUtils.isMobile && _autoPlay.value && Pref.autoPlayWifiOnly) {
        netIsWiFi = await ConnectivityUtils.isWiFi;
        if (!netIsWiFi) {
          _autoPlay.value = false;
        }
      }
    }
    if (plPlayerController.enableSponsorBlock && isBlock && !fromReset) {
      querySponsorBlock(bvid: bvid, cid: cid.value);
    }
    if (PlatformUtils.isMobile ||
        PlatformUtils.isLinux ||
        plPlayerController.cacheVideoQa == null) {
      final isWiFi = netIsWiFi ?? await ConnectivityUtils.isWiFi;
      if (plPlayerController.cacheVideoQa == null) {
        final fsQa = isWiFi ? Pref.defaultVideoQa : Pref.defaultVideoQaCellular;
        final halfScreenQa = Pref.defaultVideoQaHalfScreen;
        plPlayerController
          // 半屏与蜂窝是两个正交的画质上限，同时命中取较低者（docs/adr/0002）
          ..cacheVideoQa =
              !plPlayerController.isFullScreen.value && halfScreenQa != null
              ? min(halfScreenQa, fsQa)
              : fsQa
          ..cacheAudioQa = isWiFi
              ? Pref.defaultAudioQa
              : Pref.defaultAudioQaCellular;
      }
      preferCodecs = isWiFi ? Pref.preferCodecs : Pref.preferCodecsCellular;
    }

    if (!isCurrent()) return;
    final proxyReady = ThreadRipperManager.I.warm();
    final playInfoFuture = _getPlayInfo();
    final streamTimer = Stopwatch()..start();
    PlaybackDiagnostics.record('请求播放地址 · ${videoType.name}');
    final LoadingState<PlayUrlModel> result;
    try {
      result = await _getVideoUrl(VideoQuality.hdrVivid.code);
    } catch (_) {
      PlaybackDiagnostics.record(
        '请求播放地址异常 · ${streamTimer.elapsedMilliseconds} ms',
      );
      rethrow;
    }
    PlaybackDiagnostics.record(
      '播放地址${result.isSuccess ? '已获取' : '获取失败'} · '
      '${streamTimer.elapsedMilliseconds} ms',
    );

    if (!isCurrent()) return;
    PlayInfoData? resumeInfo;
    if (result is Success &&
        !_initialProgressSelected &&
        recordingMid != videoMid &&
        defaultST == null &&
        args['progress'] == null &&
        playedTime == null) {
      resumeInfo = (await playInfoFuture).dataOrNull;
      if (!isCurrent()) return;
    }

    if (result case Success(:final response)) {
      data = response;
      // 新 playinfo 落地：丢弃上一视频的会话，并提前预热本地代理
      ThreadRipperManager.I.beginVideo();
      await proxyReady;
      if (!isCurrent()) return;
      if (data.dash != null) await _supplementVideoQualities(response);
      if (!isCurrent()) return;

      languages.value = data.language?.items;
      currLang.value = data.curLanguage;

      volume = data.volume;

      if (!_initialProgressSelected) {
        final progress = args.remove('progress');
        _explicitStart =
            progress != null || defaultST != null || playedTime != null;
        if (progress != null) {
          defaultST = Duration(milliseconds: progress);
        } else if (defaultST == null && playedTime == null) {
          if (recordingMid == videoMid) {
            defaultST = _resolvePlayUrlStartTime(
              lastPlayTime: data.lastPlayTime,
              lastPlayCid: data.lastPlayCid,
            );
          } else if (resumeInfo != null) {
            defaultST = _resolvePlayUrlStartTime(
              lastPlayTime: resumeInfo.lastPlayTime ?? 0,
              lastPlayCid: resumeInfo.lastPlayCid,
            );
            if (defaultST != null) {
              _playbackResume = PlaybackResume(defaultST!);
            }
          }
        }
        _initialProgressSelected = true;
      }

      if (!isUgc && !fromReset && plPlayerController.enablePgcSkip) {
        if (data.clipInfoList case final clipInfoList?) {
          resetBlock();
          handleSBData(clipInfoList);
        }
      }

      if (data.acceptDesc?.contains('试看') == true) {
        SmartDialog.showToast(
          tr('pages.video.controller.showtoast_434ee61a'),
          displayTime: const Duration(seconds: 3),
        );
      }
      final dash = data.dash;
      if (dash == null) {
        if (data.durl case final durl?) {
          // it will cause all files to be opened simultaneously
          if (durl.length > 1) {
            // TODO: refa
            final sb = StringBuffer('edl://!no_chapters;');
            for (var i in durl) {
              final video = VideoUtils.getCdnUrl(
                i.playUrls,
                isBangumi: !isUgc,
                useThreadRipper: true,
                totalSize: i.size,
              );
              sb.write('%${video.length}%$video,length=${i.length! / 1000};');
            }
            videoUrl = sb.toString();
          } else {
            videoUrl = VideoUtils.getCdnUrl(
              durl.single.playUrls,
              isBangumi: !isUgc,
              useThreadRipper: true,
              totalSize: durl.single.size,
            );
          }

          audioUrl = '';

          // 实际为FLV/MP4格式，但已被淘汰，这里仅做兜底处理
          final videoQuality = VideoQuality.fromFormat(
            data.quality!,
            data.supportFormats,
          );
          firstVideo = VideoItem(
            id: data.quality!,
            baseUrl: videoUrl,
            codecs: 'avc1',
            quality: videoQuality,
          );
          _setVideoHeight();
          currentDecodeFormats = VideoDecodeFormatType.AVC;
          currentVideoQa.value = videoQuality;
          if (reinitializePlayer) {
            await initPlayerIfNeeded(autoFullScreenFlag);
          } else {
            // 从 PiP 返回时，重新初始化 SponsorBlock
            if (plPlayerController.enableSponsorBlock &&
                segmentList.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                initSkip();
              });
            }
          }
          return;
        } else {
          SmartDialog.showToast(
            tr('pages.video.controller.showtoast_8077a82e'),
          );
          _autoPlay.value = false;
          videoState.value = false;
          if (plPlayerController.isFullScreen.value) {
            plPlayerController.triggerFullScreen(status: false);
          }
          return;
        }
      }

      final video = dash.video;
      if (video == null || video.isEmpty) {
        Utils.reportError(
          'null or empty dash video:\n'
          'bvid: $bvid, cid: ${cid.value}, seasonId: $seasonId, epId: $epId, '
          'videoType: $_actualVideoType',
        );
        return;
      }
      final cacheVideoQa = plPlayerController.cacheVideoQa!;
      final (
        int targetQuality,
        FormatItem targetFormat,
        VideoDecodeFormatType targetDecode,
        VideoItem targetVideo,
      ) = VideoUtils.findTargetVideo(
        video,
        cacheVideoQa,
        response.acceptQuality,
        response.supportFormats!,
        preferCodecs,
        blockedQualities: Pref.blockedVideoQualities,
      );
      final videosList = dash.video!
          .where((e) => e.quality.code == targetQuality)
          .toList();
      firstVideo = targetVideo;
      currentDecodeFormats = targetDecode;
      currentVideoQa.value = VideoQuality.fromCode(targetQuality);
      _setVideoHeight();
      videoUrl = VideoUtils.getCdnUrl(
        firstVideo.playUrls,
        isBangumi: !isUgc,
        useThreadRipper: true,
        mimeType: firstVideo.mimeType,
        bandWidth: firstVideo.bandWidth,
        indexEnd: ThreadRipperManager.indexRangeEnd(firstVideo.segmentBase),
      );

      AudioItem? firstAudio;
      final audioList = dash.audio;
      if (audioList != null && audioList.isNotEmpty) {
        firstAudio = VideoUtils.findTargetAudio(
          audioList,
          plPlayerController.cacheAudioQa,
        );
        audioUrl = VideoUtils.getCdnUrl(
          firstAudio.playUrls,
          isBangumi: !isUgc,
          isAudio: true,
          useThreadRipper: true,
          mimeType: firstAudio.mimeType,
          bandWidth: firstAudio.bandWidth,
          indexEnd: ThreadRipperManager.indexRangeEnd(firstAudio.segmentBase),
        );
        currentAudioQa = AudioQuality.fromCode(firstAudio.id);
      } else {
        audioUrl = '';
      }
      // Thread Ripper：预加载其他清晰度的 init segment 与索引，
      // 画质切换可即时起播
      if (Pref.enableThreadRipper) {
        ThreadRipperManager.I.preloadOtherQualities([
          for (final e in videosList)
            PreloadStream(
              // 键必须与画质切换时 getCdnUrl 的改写结果一致，缓存才可命中
              fileKey: VideoUtils.getCdnUrl(e.playUrls),
              baseUrl: e.baseUrl,
              playUrls: e.playUrls,
              isAudio: false,
              segmentBase: e.segmentBase,
              bandWidth: e.bandWidth,
              currentVideoUrl: firstVideo.baseUrl,
              currentAudioUrl: firstAudio?.baseUrl,
            ),
          for (final e in audioList ?? const <AudioItem>[])
            PreloadStream(
              fileKey: VideoUtils.getCdnUrl(e.playUrls, isAudio: true),
              baseUrl: e.baseUrl,
              playUrls: e.playUrls,
              isAudio: true,
              segmentBase: e.segmentBase,
              bandWidth: e.bandWidth,
              currentVideoUrl: firstVideo.baseUrl,
              currentAudioUrl: firstAudio?.baseUrl,
            ),
        ]);
      }
      if (reinitializePlayer) {
        await initPlayerIfNeeded(autoFullScreenFlag);
      } else {
        // 从 PiP 返回时，播放器已在运行，但需要重新初始化 SponsorBlock 的跳过监听器
        if (plPlayerController.enableSponsorBlock && segmentList.isNotEmpty) {
          // 等待播放器就绪
          WidgetsBinding.instance.addPostFrameCallback((_) {
            initSkip();
          });
        }
      }
    } else {
      _autoPlay.value = false;
      videoState.value = false;
      if (plPlayerController.isFullScreen.value) {
        plPlayerController.triggerFullScreen(status: false);
      }
      result.toast();
    }
  }

  final _postDrafts = SegmentDrafts(SponsorBlock.postSkipSegments);

  void onBlock(BuildContext context) {
    final media = plPlayerController;
    final target = (bvid: bvid, cid: cid.value);
    final player = media.videoPlayerController;
    bool current() =>
        !_resourcesDisposed &&
        cid.value == target.cid &&
        bvid == target.bvid &&
        identical(media, plPlayerController) &&
        media.matchesVideoSource(bvid: target.bvid, cid: target.cid);
    double position() => media.positionInMilliseconds / 1000;
    final draft = _postDrafts.edit(target, position());
    final modal = media.isFullScreen.value || showVideoSheet;
    final child = PostPanel(
      enableSlide: !modal,
      draft: draft,
      current: current,
      position: position,
      duration: media.durationInMilliseconds / 1000,
      preview: player == null
          ? null
          : SegmentPreview(
              current: () =>
                  current() && identical(player, media.videoPlayerController),
              positions: player.stream.position,
              seek: media.seekTo,
              playIfPaused: () async {
                if (!player.state.playing) await media.play();
              },
            ),
      applied: (rows) async {
        if (!current()) return;
        await handleSBData(rows);
        if (current() && blockListener == null) initSkip();
      },
    );
    if (modal) {
      showVideoBottomSheet(
        context,
        child: media.darkVideoPage
            ? Theme(data: appTheme.darkTheme, child: child)
            : child,
      );
    } else {
      childKey.currentState?.showBottomSheet(
        constraints: const BoxConstraints(),
        (context) => child,
      );
    }
  }

  ListSignal<Subtitle> subtitles = ListSignal<Subtitle>([]);
  final danmakuMaskController = DanmakuMaskController();
  final subtitleLibrary = SubtitleLibrary(
    body: subtitleSource.body,
    bytes: subtitleSource.bytes,
  );
  late final Signal<int> vttSubtitlesIndex = signal(-1);
  late final Signal<bool> showVP = signal(Pref.showViewPointsOverlay);
  late final ListSignal<ViewPointSegment> viewPointList = ListSignal(
    <ViewPointSegment>[],
  );

  ({List<SegmentItemModel> items, bool useBlockConfig, bool isBlockSource})?
  _resolveLocalSkipSegments(DownloadPlaybackMeta meta) {
    final clipInfo = meta.clipInfo;
    if (entry.ep != null &&
        plPlayerController.enablePgcSkip &&
        clipInfo != null &&
        clipInfo.items.isNotEmpty) {
      return (
        items: clipInfo.toSegmentItemModels(),
        useBlockConfig: false,
        isBlockSource: false,
      );
    }
    final sponsorBlock = meta.sponsorBlock;
    if (plPlayerController.enableSponsorBlock &&
        sponsorBlock != null &&
        sponsorBlock.items.isNotEmpty) {
      return (
        items: sponsorBlock.toSegmentItemModels(),
        useBlockConfig: true,
        isBlockSource: true,
      );
    }
    return null;
  }

  Future<void> _loadLocalPlaybackMeta() async {
    final localEntry = entry;
    final localCid = cid.value;
    final metaFile = File(
      path.join(entry.entryDirPath, MediaFiles.playbackMetaName),
    );
    if (!metaFile.existsSync()) {
      return;
    }
    try {
      final meta = DownloadPlaybackMeta.fromJson(
        (jsonDecode(await metaFile.readAsString()) as Map)
            .cast<String, dynamic>(),
      );
      if (isClosed || entry != localEntry || cid.value != localCid) return;
      final durationMs = data.timeLength ?? entry.totalTimeMilli;
      final chapters = meta.chapters;
      if (plPlayerController.showViewPoints &&
          durationMs > 0 &&
          viewPointList.isEmpty &&
          chapters != null) {
        viewPointList.value = chapters.items
            .where((item) => item.toMs != null)
            .map((item) {
              final toMs = item.toMs!;
              return ViewPointSegment(
                end: (toMs / durationMs).clamp(0.0, 1.0),
                title: item.content,
                url: item.imgUrl,
                from: item.fromMs == null ? null : item.fromMs! ~/ 1000,
                to: toMs ~/ 1000,
              );
            })
            .toList();
      }
      final resolved = entry.segments?.isNotEmpty == true
          ? null
          : _resolveLocalSkipSegments(meta);
      if (resolved != null) {
        resetBlock();
        await handleSBData(
          resolved.items,
          useBlockConfig: resolved.useBlockConfig,
          isBlockSource: resolved.isBlockSource,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('load local playback meta failed: $e');
      }
    }
  }

  Future<void> _loadFileSubtitles() async {
    final localEntry = entry;
    final localCid = cid.value;
    await setSecondarySubtitle(0);
    final validSubs = <Subtitle>[
      ...?entry.subtitles?.whereType<LocalSubtitle>().where(
        (sub) => File(sub.path).existsSync(),
      ),
    ];
    if (isClosed || entry != localEntry || cid.value != localCid) return;
    final indexFile = File(
      path.join(
        entry.entryDirPath,
        MediaFiles.subtitleDir,
        MediaFiles.subtitleIndexName,
      ),
    );
    var loaded = <Subtitle>[];
    if (indexFile.existsSync()) {
      try {
        final jsonList = (jsonDecode(await indexFile.readAsString()) as List)
            .cast<Map<String, dynamic>>();
        loaded = jsonList.map(Subtitle.fromJson).toList();
      } catch (e) {
        if (kDebugMode) debugPrint('_loadFileSubtitles parse failed: $e');
      }
    }

    if (isClosed || entry != localEntry || cid.value != localCid) return;

    final languages = validSubs.map((sub) => sub.lan).toSet();
    final legacyPaths = <Subtitle, String>{};
    for (final sub in loaded) {
      if (languages.contains(sub.lan)) continue;
      final vttPath = path.join(
        entry.entryDirPath,
        MediaFiles.subtitleDir,
        MediaFiles.subtitleVttName(sub.lan),
      );
      if (File(vttPath).existsSync()) {
        legacyPaths[sub] = vttPath;
        languages.add(sub.lan);
        validSubs.add(sub);
      }
    }
    if (validSubs.isEmpty ||
        isClosed ||
        entry != localEntry ||
        cid.value != localCid) {
      return;
    }

    validSubs.sort();
    subtitleLibrary.clear();
    legacyPaths.forEach(
      (track, file) =>
          subtitleLibrary.remember(track, SubtitleAsset.file(file)),
    );
    await _setSubtitle(validSubs);
  }

  Future<void> importSubtitle(String path, String name) async {
    final source = _sourceRevision;
    final track = Subtitle(
      id: null,
      lan: '',
      lanDoc: name.split('.').firstOrNull ?? name,
    );
    final asset = await subtitleLibrary.local(path, name);
    if (isClosed || source != _sourceRevision) return;
    subtitleLibrary.remember(track, asset);
    subtitles.add(track);
    await setSubtitle(subtitles.length);
  }

  // 设定字幕轨道
  Future<void> setSubtitle(int index) async {
    if (index <= 0) {
      await plPlayerController.videoPlayerController?.setSubtitleTrack(.no());
      vttSubtitlesIndex.value = index;
      return;
    }

    // 防御性兜底:主副不能同轨。正常路径下选择器已将副字幕所在轨置灰,
    // 此处仅防绕过 UI 的调用或面板打开期间的状态竞态;冲突时副字幕让位。
    if (index == vttSecondarySubtitlesIndex.value) {
      await setSecondarySubtitle(0);
    }

    final subUri = await _resolveVttUri(index - 1);
    if (isClosed || subUri == null) return;
    final sub = subtitles[index - 1];
    await plPlayerController.videoPlayerController?.setSubtitleTrack(
      SubtitleTrack(subUri, sub.lanDoc, sub.lan, uri: true),
    );
    vttSubtitlesIndex.value = index;
  }

  // 副字幕(双语字幕):0 表示关闭,>0 对应 subtitles[index - 1]
  late final Signal<int> vttSecondarySubtitlesIndex = signal(0);

  Future<void> setSecondarySubtitle(int index) async {
    final player = plPlayerController.videoPlayerController;

    // index == 主字幕轨为防御性兜底(UI 已置灰该项),与 setSubtitle 的
    // 守卫同规则:冲突时副字幕让位,即视为关闭副字幕。
    if (index <= 0 || index == vttSubtitlesIndex.value) {
      vttSecondarySubtitlesIndex.value = 0;
      await player?.setSecondarySubtitleTrack(.no());
      return;
    }

    if (player == null) return;

    final subUri = await _resolveVttUri(index - 1);
    if (isClosed || subUri == null) return;
    final sub = subtitles[index - 1];
    await player.setSecondarySubtitleTrack(
      SubtitleTrack(subUri, sub.lanDoc, sub.lan, uri: true),
    );
    vttSecondarySubtitlesIndex.value = index;
  }

  Future<String?> _resolveVttUri(int subIdx) async {
    if (subIdx < 0 || subIdx >= subtitles.length) return null;
    final track = subtitles[subIdx];
    final source = _sourceRevision;
    bool current() =>
        !isClosed &&
        source == _sourceRevision &&
        subIdx < subtitles.length &&
        identical(track, subtitles[subIdx]);
    try {
      final data = await subtitleLibrary.resolve(track);
      return current() ? data?.uri : null;
    } catch (error) {
      if (current()) {
        SmartDialog.showToast(
          tr('pages.video.controller.showtoast_a961b880', [error.runtimeType]),
        );
      }
      return null;
    }
  }

  // interactive video
  int? graphVersion;
  EdgeInfoData? steinEdgeInfo;
  late final Signal<bool> showSteinEdgeInfo = signal(false);

  Future<void> getSteinEdgeInfo([int? edgeId]) async {
    steinEdgeInfo = null;
    try {
      final res = await biliHttp.get(
        Api.storyEdge,
        queryParameters: {
          'bvid': bvid,
          'graph_version': graphVersion,
          'edge_id': ?edgeId,
        },
      );
      if (res.data['code'] == 0) {
        steinEdgeInfo = EdgeInfoData.fromJson(res.data['data']);
      } else {
        if (kDebugMode) {
          debugPrint('getSteinEdgeInfo error: ${res.data['message']}');
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('getSteinEdgeInfo: $e');
    }
  }

  late final bool continuePlayingPart = Pref.continuePlayingPart;
  bool _partResumeChecked = false;
  bool _explicitStart = false;
  VoidCallback? _pendingPartResume;

  void onPartsLoaded() {
    final resume = _pendingPartResume;
    _pendingPartResume = null;
    resume?.call();
  }

  Future<bool> resumeLastPart(
    UgcIntroController intro,
    PlayInfoData info,
  ) async {
    if (_partResumeChecked || !continuePlayingPart) return false;
    _partResumeChecked = true;
    final lastCid = info.lastPlayCid;
    final pages = intro.videoDetail.value.pages;
    if (lastCid == null ||
        lastCid <= 0 ||
        lastCid == cid.value ||
        pages == null ||
        pages.length < 2) {
      return false;
    }
    final index = pages.indexWhere((part) => part.cid == lastCid);
    if (index < 0) return false;
    if (!prefs.read(K.autoResumePart) ||
        _explicitStart ||
        _playbackResume.hasUserTarget) {
      onAddItem(index);
      return false;
    }

    final time = info.lastPlayTime ?? 0;
    final changed = await intro.onChangeEpisode(
      pages[index],
      seekTo: time > 0 ? Duration(milliseconds: time) : null,
    );
    if (changed && cid.value == lastCid && _ownsPlayback) {
      SmartDialog.showToast(
        tr('pages.video.controller.showtoast_4d32954f', [index + 1]),
      );
    }
    return changed;
  }

  Duration? _resolvePlayUrlStartTime({
    required int lastPlayTime,
    required int? lastPlayCid,
  }) {
    return lastPlayTime > 0 && _canUseLastPlayTime(lastPlayCid)
        ? Duration(milliseconds: lastPlayTime)
        : null;
  }

  bool _canUseLastPlayTime(int? lastPlayCid) {
    if (lastPlayCid != null && lastPlayCid != 0) {
      return lastPlayCid == cid.value;
    }
    // PGC/PUGV progress can come from watch_progress without last_play_cid.
    return (_actualVideoType ?? videoType) != VideoType.ugc;
  }

  Future<LoadingState<PlayInfoData>> _getPlayInfo() {
    final mid = activeAccounts.get(AccountType.heartbeat).mid;
    if (_playInfoMid != mid) _playInfoFuture = null;
    _playInfoMid = mid;
    return _playInfoFuture ??= VideoHttp.playInfo(
      bvid: bvid,
      cid: cid.value,
      seasonId: seasonId,
      epId: epId,
    ).catchError((Object e) => Failure(e.toString()));
  }

  Future<void> _queryPlayInfo() async {
    final revision = _sourceRevision;
    final requestedCid = cid.value;
    final requestedBvid = bvid;
    final recordingMid = activeAccounts.get(AccountType.heartbeat).mid;
    bool isCurrent() =>
        _ownsPlayback &&
        revision == _sourceRevision &&
        requestedCid == cid.value &&
        requestedBvid == bvid &&
        recordingMid == activeAccounts.get(AccountType.heartbeat).mid &&
        plPlayerController.isCurrentVideoSource(
          bvid: requestedBvid,
          cid: requestedCid,
        );
    vttSubtitlesIndex.value = 0;
    final res = await _getPlayInfo();
    if (!isCurrent()) return;
    subtitleLibrary.clear();
    // 副字幕不跨 P/视频保留;同时清掉 mpv 的 secondary-sid 选项,
    // 避免残留选项与下个视频 sub-add 产生的轨道 id 冲突
    await setSecondarySubtitle(0);
    if (!isCurrent()) return;
    if (plPlayerController.showViewPoints) {
      viewPointList.clear();
    }
    if (res case Success(:final response)) {
      if (requestedCid == cid.value) {
        final dmMask = response.dmMask;
        danmakuMaskController.setSource(
          dmMask?.cid == requestedCid ? dmMask : null,
        );
      }
      // interactive video
      if (isUgc && graphVersion == null) {
        try {
          if (ugcIntroCtr.videoDetail.value.rights?.isSteinGate == 1) {
            graphVersion = response.interaction?.graphVersion;
            getSteinEdgeInfo();
          }
        } catch (e) {
          if (kDebugMode) debugPrint('handle stein: $e');
        }
      }

      if (isUgc &&
          continuePlayingPart &&
          !_partResumeChecked &&
          Get.isRegistered<UgcIntroController>(tag: heroTag)) {
        // 播放信息和分 P 列表并行加载，等两者都就绪再决定是否切换。
        if (ugcIntroCtr.videoDetail.value.pages == null) {
          _pendingPartResume = () {
            if (isCurrent()) unawaited(resumeLastPart(ugcIntroCtr, response));
          };
        } else if (await resumeLastPart(ugcIntroCtr, response) ||
            !isCurrent()) {
          return;
        }
      }

      if (plPlayerController.showViewPoints &&
          response.viewPoints?.firstOrNull?.type == 2) {
        try {
          final duration = (data.timeLength! / 1000);
          viewPointList.value = response.viewPoints!
              .map((e) => e.toSegment(duration))
              .toList();
        } catch (_) {}
      }

      if (response.subtitle?.subtitles case final sub? when (sub.isNotEmpty)) {
        _setSubtitle(sub);
      } else if (!activeAccounts.heartbeat.isLogin) {
        final res = await DmGrpc.dmView(aid, cid.value);
        if (!isCurrent()) return;
        if (res case Success(:final response)) {
          if (DmGrpc.dmViewToSubtitle(response) case final sub?
              when (sub.isNotEmpty)) {
            _setSubtitle(sub);
          }
        } else {
          res.toast();
        }
      }
    }
  }

  Future<void> _setSubtitle(List<Subtitle> sub) async {
    final subtitleCid = cid.value;
    subtitles.value = sub;
    final idx = switch (Pref.subtitlePreferenceV2) {
      .off => 0,
      .on => 1,
      .withoutAi => sub.first.lan.startsWith('ai') ? 0 : 1,
      .auto =>
        !sub.first.lan.startsWith('ai') ||
                (PlatformUtils.isMobile &&
                    (await FlutterVolumeController.getVolume() ?? 0.0) <= 0.0)
            ? 1
            : 0,
    };
    if (!isClosed &&
        cid.value == subtitleCid &&
        identical(subtitles.firstOrNull, sub.firstOrNull)) {
      await setSubtitle(idx);
    }
  }

  void updateMediaListHistory(int aid) {
    if (args['sortField'] != null) {
      VideoHttp.medialistHistory(
        desc: _listOrder.isDesc ? 1 : 0,
        oid: aid,
        upperMid: args['mediaId'],
      );
    }
  }

  void makeHeartBeat() {
    if (plPlayerController.enableHeart &&
        !plPlayerController.playerStatus.isCompleted &&
        playedTime != null) {
      try {
        plPlayerController.makeHeartBeat(
          data.timeLength != null
              ? (data.timeLength! - playedTime!.inMilliseconds).abs() <= 1000
                    ? -1
                    : playedTime!.inSeconds
              : playedTime!.inSeconds,
          type: HeartBeatType.completed,
          isManual: true,
          playbackResume: _playbackResume,
          aid: aid,
          bvid: bvid,
          cid: cid.value,
          epid: isUgc ? null : epId,
          seasonId: isUgc ? null : seasonId,
          pgcType: isUgc ? null : pgcType,
          videoType: videoType,
        );
      } catch (_) {}
    }
  }

  bool _resourcesDisposed = false;
  int _pendingStaleRouteDeletes = 0;

  /// Pop 收起动画未结束即被新页面复用时，标记即将到达的旧路由延迟删除，
  /// 防止旧路由 dispose 误关闭已复用的活跃 controller。
  void expectStaleRouteDelete() {
    _pendingStaleRouteDeletes++;
  }

  void _disposeOwnedResources() {
    _replies?.dispose();
    _replies = null;
    firstFrame.dispose();
    endScreen.dismiss();
    cancelBlockListener();
    stopSkipTimer();
    _dmTrendTaskId++;
    _dmFetchTaskId++;
    cid.dispose();
    // 退出页面（小窗保留除外）：丢弃 Thread Ripper 会话与代理登记
    ThreadRipperManager.I.endVideo();
    introScrollCtr?.dispose();
    introScrollCtr = null;
    if (tabCtr.animation != null) {
      tabCtr.dispose();
    }
    _scrollCtr?.dispose();
    _scrollCtr = null;
    animController
      ?..removeListener(_animListener)
      ..dispose();
    animController = null;
    subtitles.clear();
    subtitleLibrary.clear();
    _acceptingAudioSync = false;
    _pendingAudioSyncPosition = null;
    danmakuMaskController.dispose();
    Get.delete<AiChatController>(tag: heroTag);
  }

  /// 退休小窗保活的旧视频详情 controller：路由 pop 时 onClose 因 isEnteringPip
  /// 跳过了清理，小窗关闭或被抢占后在 overlay 移除且脱离 build 阶段后调用。
  /// 仅当单例仍绑定本实例回调时才解绑 onNeedsPlayerInit，且不 pause，避免误伤新视频。
  void disposeAfterPip() {
    isEnteringPip = false;
    _pendingStaleRouteDeletes = 0;
    _unbindNeedsPlayerInitIfOwned();
    if (_resourcesDisposed) return;
    _resourcesDisposed = true;
    _disposeOwnedResources();
    super.onClose();
  }

  @override
  void onClose() {
    if (_pendingStaleRouteDeletes > 0) {
      _pendingStaleRouteDeletes--;
      $reopenLifeCycle();
      return;
    }
    if (isEnteringPip) {
      // 正在进入小窗，保留资源与 onNeedsPlayerInit 回调
      return;
    }
    _unbindNeedsPlayerInitIfOwned();
    if (_resourcesDisposed) return;
    _resourcesDisposed = true;
    // 页面 pop 后 GetX 才延迟触发 onClose，此时播放器单例可能已被下层视频页
    // 重新接管（didPopNext -> playerInit 恢复播放）；仅当单例仍持有本页内容时
    // 才暂停，否则会与下层页面的恢复播放竞速
    if (plPlayerController.isCurrentVideoSource(bvid: bvid, cid: cid.value)) {
      plPlayerController.pause();
    }
    if (isFileSource) {
      cacheLocalProgress();
    }
    _disposeOwnedResources();
    super.onClose();
  }

  void onReset({bool isStein = false}) {
    firstFrame.finish();
    endScreen.reset();
    if (isFileSource) {
      cacheLocalProgress();
    }

    playedTime = null;
    _acceptingAudioSync = false;
    _pendingAudioSyncPosition = null;
    _sourceRevision++;
    _partResumeChecked = true;
    _pendingPartResume = null;
    isQuerying = false;
    _playInfoFuture = null;
    _initialProgressSelected = false;
    _playbackResume = PlaybackResume();
    _dmTrendTaskId++;
    dmTrend.value = null;
    // 切分P/视频时作废全量弹幕任务并清空弹幕数
    _dmFetchTaskId++;
    _dmElemsFuture = null;
    _dmElemsCid = null;
    dmCount.value = null;
    defaultST = null;
    videoUrl = null;
    audioUrl = null;

    // danmaku
    savedDanmaku = null;
    danmakuMaskController.setSource(null);

    // subtitle
    subtitles.clear();
    vttSubtitlesIndex.value = -1;
    subtitleLibrary.clear();

    if (plPlayerController.showViewPoints) {
      viewPointList.clear();
    }
    // 小窗模式保留播放进度上下文，不重置跳过片段（上游无小窗概念，条件来自本 fork）
    if (!PipOverlayService.isInPipMode && blockConfig.enableBlock) {
      resetBlock();
    }

    // volume
    volume = null;

    if (!isFileSource) {
      // language
      languages.value = null;
      currLang.value = null;

      // interactive video
      if (!isStein) {
        graphVersion = null;
      }
      steinEdgeInfo = null;
      showSteinEdgeInfo.value = false;
    }
  }

  late final Signal<LoadingState<List<double>>?> dmTrend =
      Signal<LoadingState<List<double>>?>(null);
  late final Signal<bool> showDmTrendChart = signal(true);
  int _dmTrendTaskId = 0;

  /// 当前分P弹幕数（null 表示尚未就绪）
  late final Signal<int?> dmCount = Signal<int?>(null);
  int _dmFetchTaskId = 0;
  int? _dmElemsCid;
  Future<List<DanmakuElem>?>? _dmElemsFuture;

  /// 拉取当前分P的全量弹幕；同一分P内进行中的请求与成功结果共享，
  /// 避免弹幕数（[_getDmCount]）与高能进度条（[_tryBuildLocalDmTrend]）各发一次请求
  Future<List<DanmakuElem>?> _fetchAllDanmaku() {
    final cid = this.cid.value;
    final cached = _dmElemsFuture;
    if (_dmElemsCid == cid && cached != null) {
      return cached;
    }
    final taskId = ++_dmFetchTaskId;
    bool shouldCancel() => taskId != _dmFetchTaskId || isClosed;
    final durationMs =
        data.timeLength ?? plPlayerController.durationInMilliseconds;
    final future =
        DanmakuDensityTrend.fetchAll(
          cid: cid,
          durationMs: durationMs,
          shouldCancel: shouldCancel,
        ).then((elems) {
          // 失败不留缓存，同一分P内下次触发可重试；被更新的任务顶掉时不动缓存
          if (elems == null && taskId == _dmFetchTaskId) {
            _dmElemsCid = null;
            _dmElemsFuture = null;
          }
          return elems;
        });
    _dmElemsCid = cid;
    _dmElemsFuture = future;
    return future;
  }

  Future<void> _getDmCount() async {
    if (isFileSource) return;
    final requestCid = cid.value;
    final elems = await _fetchAllDanmaku();
    if (elems == null || isClosed || cid.value != requestCid) return;
    dmCount.value = elems.length;
  }

  Future<void> ensureDmCount() async {
    if (!isClosed &&
        !isFileSource &&
        dmCount.value == null &&
        videoState.value) {
      await _getDmCount();
    }
  }

  Future<void> _getDmTrend() async {
    final source = plPlayerController.dmChartSource;
    if (!source.isEnabled || (isFileSource && !source.enableLocalDensity)) {
      dmTrend.value = null;
      return;
    }

    final taskId = ++_dmTrendTaskId;
    final requestCid = cid.value;
    final localDir = isFileSource ? entry.entryDirPath : null;
    bool shouldCancel() =>
        taskId != _dmTrendTaskId ||
        isClosed ||
        cid.value != requestCid ||
        (localDir != null && entry.entryDirPath != localDir);

    dmTrend.value = LoadingState<List<double>>.loading();

    if (localDir != null) {
      var durationMs = entry.totalTimeMilli;
      if (durationMs <= 0 &&
          plPlayerController.isCurrentVideoSource(
            bvid: bvid,
            cid: requestCid,
          )) {
        final localSource = plPlayerController.dataSource;
        if (localSource is FileSource && localSource.dir == localDir) {
          durationMs =
              plPlayerController
                  .videoPlayerController
                  ?.state
                  .duration
                  .inMilliseconds ??
              0;
        }
      }
      final local = await DanmakuDensityTrend.buildFromFile(
        filePath: path.join(localDir, MediaFiles.danmakuName),
        cid: requestCid,
        durationMs: durationMs,
        shouldCancel: shouldCancel,
      );
      if (shouldCancel()) return;
      dmTrend.value = local?.isNotEmpty == true
          ? Success(local!)
          : const Failure(null);
      return;
    }

    if (source.enableOfficial) {
      final official = await _tryGetOfficialDmTrend();
      if (shouldCancel()) return;
      if (official?.isNotEmpty == true) {
        dmTrend.value = Success(official!);
        return;
      }
      if (!source.enableLocalDensity) {
        dmTrend.value = const Failure(null);
        return;
      }
    }

    if (source.enableLocalDensity) {
      final local = await _tryBuildLocalDmTrend(shouldCancel);
      if (shouldCancel()) return;
      if (local?.isNotEmpty == true) {
        dmTrend.value = Success(local!);
        return;
      }
    }

    dmTrend.value = const Failure(null);
  }

  Future<List<double>?> _tryGetOfficialDmTrend() async {
    try {
      final res = await biliHttp.get(
        'https://bvc.bilivideo.com/pbp/data',
        queryParameters: {
          'aid': aid,
          'bvid': bvid,
          'cid': cid.value,
          'r': 'loader',
        },
        options: Options(
          headers: {
            'user-agent': BrowserUa.pc,
            'origin': 'https://www.bilibili.com',
            'referer': 'https://www.bilibili.com/video/$bvid',
          },
        ),
      );
      dynamic json;
      try {
        json = (res.data['modules'] as List).first['params']['data'];
      } catch (_) {
        json = res.data;
      }
      final data = PbpData.fromJson(json);
      final stepSec = data.stepSec ?? 0;
      if (stepSec != 0 && data.events?.eDefault?.isNotEmpty == true) {
        return data.events!.eDefault!;
      }
    } catch (e) {
      if (kDebugMode) debugPrint('_tryGetOfficialDmTrend: $e');
    }
    return null;
  }

  Future<List<double>?> _tryBuildLocalDmTrend(
    bool Function() shouldCancel,
  ) async {
    try {
      final durationMs =
          data.timeLength ?? plPlayerController.durationInMilliseconds;
      final elems = await _fetchAllDanmaku();
      if (shouldCancel() || elems == null) return null;
      return await DanmakuDensityTrend.build(
        cid: cid.value,
        durationMs: durationMs,
        elems: elems,
      );
    } catch (e, s) {
      if (kDebugMode) debugPrint('_tryBuildLocalDmTrend: $e');
      Utils.reportError(e, s);
      return null;
    }
  }

  void showNoteList(BuildContext context) {
    String? title;
    try {
      title = ugcIntroCtr.videoDetail.value.title;
    } catch (_) {}
    if (plPlayerController.isFullScreen.value || showVideoSheet) {
      final child = NoteListPage(
        oid: aid,
        enableSlide: false,
        heroTag: heroTag,
        isStein: graphVersion != null,
        title: title,
      );
      showVideoBottomSheet(
        context,
        child: plPlayerController.darkVideoPage
            ? Theme(data: appTheme.darkTheme, child: child)
            : child,
      );
    } else {
      childKey.currentState?.showBottomSheet(
        constraints: const BoxConstraints(),
        (context) => NoteListPage(
          oid: aid,
          heroTag: heroTag,
          isStein: graphVersion != null,
          title: title,
        ),
      );
    }
  }

  @pragma('vm:notify-debugger-on-exception')
  bool onSkipSegment() {
    try {
      if (plPlayerController.enableBlock) {
        if (listData.lastOrNull case final SegmentModel item) {
          onSkip(item);
          onRemoveItem(listData.indexOf(item), item);
          return true;
        }
      }
    } catch (e, s) {
      Utils.reportError(e, s);
    }
    return false;
  }

  void toAudioPage() {
    int? id;
    int? extraId;
    PlaylistSource from = PlaylistSource.UP_ARCHIVE;
    if (isPlayAll) {
      id = args['mediaId'];
      extraId = sourceType.extraId;
      from = sourceType.playlistSource!;
    } else if (isUgc) {
      try {
        id = ugcIntroCtr.videoDetail.value.ugcSeason?.id;
        if (id != null) {
          extraId = 8;
          from = PlaylistSource.MEDIA_LIST;
        }
      } catch (_) {}
    }
    _pendingAudioSyncPosition = null;
    _acceptingAudioSync = _autoPlay.value;
    AudioPage.toAudioPage(
      itemType: 1,
      id: id,
      oid: aid,
      subId: [cid.value],
      from: from,
      heroTag: _autoPlay.value ? heroTag : null,
      start: playedTime,
      audioUrl: audioUrl,
      extraId: extraId,
    );
  }

  Future<void> onDownload(BuildContext context) async {
    VideoDetailData? videoDetail;
    List<ugc.BaseEpisodeItem>? episodes;
    PgcInfoModel? pgcItem;
    if (isUgc) {
      try {
        videoDetail = ugcIntroCtr.videoDetail.value;
        if (videoDetail.ugcSeason?.sections case final sections?) {
          episodes = <ugc.BaseEpisodeItem>[];
          for (final i in sections) {
            if (i.episodes case final e?) {
              episodes.addAll(e);
            }
          }
        } else {
          episodes = videoDetail.pages;
        }
      } catch (e, s) {
        if (kDebugMode) {
          debugPrint('download ugc: $e\n\n$s');
        }
      }
    } else {
      try {
        pgcItem = pgcIntroCtr.pgcItem;
        episodes = pgcItem.episodes;
      } catch (e, s) {
        if (kDebugMode) {
          debugPrint('download pgc: $e\n\n$s');
        }
      }
    }
    if (episodes != null && episodes.isNotEmpty) {
      final downloadService = offline.queue;
      await downloadService.waitForInitialization;
      if (!context.mounted) {
        return;
      }
      final Set<int> cidSet = downloadService.downloadList
          .followedBy(downloadService.waitDownloadQueue)
          .map((e) => e.cid)
          .toSet();
      final targetCid = isUgc && videoDetail?.hasSeason == true
          ? ugcIntroCtr.seasonCid ?? cid.value
          : cid.value;
      final index = episodes.indexWhere((e) => e.cid == targetCid);

      showModalBottomSheet(
        context: context,
        useSafeArea: true,
        isScrollControlled: true,
        constraints: BoxConstraints(
          maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
        ),
        builder: (context) {
          final maxChildSize =
              PlatformUtils.isMobile &&
                  !(MediaQuery.orientationOf(context) == Orientation.portrait)
              ? 1.0
              : 0.7;
          return DraggableScrollableSheet(
            snap: true,
            expand: false,
            minChildSize: 0,
            snapSizes: [maxChildSize],
            maxChildSize: maxChildSize,
            initialChildSize: maxChildSize,
            builder: (context, scrollController) => DownloadPanel(
              index: index,
              videoDetail: videoDetail,
              pgcItem: pgcItem,
              episodes: episodes!,
              scrollController: scrollController,
              videoDetailController: this,
              heroTag: heroTag,
              ugcIntroController: isUgc ? ugcIntroCtr : null,
              cidSet: cidSet,
            ),
          );
        },
      );
    }
  }

  void editPlayUrl() {
    String videoUrl = this.videoUrl ?? '';
    String audioUrl = this.audioUrl ?? '';
    Widget textField({
      required String label,
      required String initialValue,
      required ValueChanged<String> onChanged,
    }) => TextFormField(
      minLines: 1,
      maxLines: 3,
      onChanged: onChanged,
      initialValue: initialValue,
      decoration: InputDecoration(
        label: Text(label),
        border: const OutlineInputBorder(),
      ),
    );
    showDialog(
      context: Get.context!,
      builder: (context) => AlertDialog(
        constraints: Style.dialogFixedConstraints,
        title: Text(tr('pages.video.controller.text_7fd2e035')),
        content: Column(
          spacing: 20,
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            textField(
              label: 'Video Url',
              initialValue: videoUrl,
              onChanged: (value) => videoUrl = value,
            ),
            textField(
              label: 'Audio Url',
              initialValue: audioUrl,
              onChanged: (value) => audioUrl = value,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              finishRoute(context);
              this.videoUrl = videoUrl;
              this.audioUrl = audioUrl;
              playerInit();
            },
            child: Text(tr('pages.video.controller.text_fac2a67a')),
          ),
        ],
      ),
    );
  }

  ThemeData get theme => appTheme.theme;

  @pragma('vm:notify-debugger-on-exception')
  Future<void> onCast() async {
    SmartDialog.showLoading();
    final res = await VideoHttp.tvPlayUrl(
      cid: cid.value,
      objectId: epId ?? aid,
      playurlType: epId != null ? 2 : 1,
      qn: currentVideoQa.value?.code,
    );
    SmartDialog.dismiss();
    if (res case Success(:final response)) {
      final first = response.durl?.firstOrNull;
      if (first == null || first.playUrls.isEmpty) {
        SmartDialog.showToast(tr('pages.video.controller.showtoast_8c330995'));
        return;
      }
      final url = VideoUtils.getCdnUrl(first.playUrls, isBangumi: !isUgc);

      String? title;
      try {
        if (isUgc) {
          title = Get.find<UgcIntroController>(tag: heroTag)
              .videoDetail
              .value
              .title;
        } else {
          title = Get.find<PgcIntroController>(tag: heroTag)
              .videoDetail
              .value
              .title;
        }
      } catch (_) {}
      if (kDebugMode) {
        debugPrint(title);
      }
      nav.open(RouteId.dlna, parameters: {'url': url, 'title': ?title});
    } else {
      res.toast();
    }
  }
}
