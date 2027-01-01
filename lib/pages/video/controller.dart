import 'dart:async';
import 'dart:convert' show jsonDecode;
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:dio/dio.dart' show Options;
import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart'
    show ExtendedNestedScrollViewState;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_volume_controller/flutter_volume_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:screen_brightness_platform_interface/screen_brightness_platform_interface.dart';

import 'package:pilinarafuture/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/common/widgets/search_text.dart';
import 'package:pilinarafuture/common/widgets/video_sheet.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/audio/presentation/navigation.dart';
import 'package:pilinarafuture/features/chat/application/playback.dart';
import 'package:pilinarafuture/features/danmaku/rendering/mask/controller.dart';
import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/presentation/first_frame.dart';
import 'package:pilinarafuture/features/player/presentation/progress_track.dart';
import 'package:pilinarafuture/features/replies/application/start.dart';
import 'package:pilinarafuture/features/replies/presentation/video.dart';
import 'package:pilinarafuture/features/segments/application/drafts.dart';
import 'package:pilinarafuture/features/segments/application/policy.dart';
import 'package:pilinarafuture/features/segments/application/preview.dart';
import 'package:pilinarafuture/features/segments/presentation/skip_controls.dart';
import 'package:pilinarafuture/features/subtitles/application/library.dart';
import 'package:pilinarafuture/features/subtitles/application/session.dart';
import 'package:pilinarafuture/features/subtitles/data/source.dart';
import 'package:pilinarafuture/features/video/application/arguments.dart';
import 'package:pilinarafuture/features/video/application/clip.dart';
import 'package:pilinarafuture/features/video/application/introduction.dart';
import 'package:pilinarafuture/features/video/application/media_queue.dart';
import 'package:pilinarafuture/features/video/data/media_page.dart';
import 'package:pilinarafuture/features/video/presentation/related.dart';
import 'package:pilinarafuture/features/video/presentation/stream_addresses.dart';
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
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';
import 'package:pilinarafuture/models_new/video/video_pbp/data.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/data.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/subtitle.dart';
import 'package:pilinarafuture/models_new/video/video_stein_edgeinfo/data.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/ai_chat/controller.dart';
import 'package:pilinarafuture/pages/video/end_screen_state.dart';
import 'package:pilinarafuture/pages/video/medialist/view.dart';
import 'package:pilinarafuture/pages/video/note/view.dart';
import 'package:pilinarafuture/pages/video/post_panel/view.dart';
import 'package:pilinarafuture/pages/video/reply/controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/mini_player.dart';
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/policy.dart';
import 'package:pilinarafuture/playback/progress.dart';
import 'package:pilinarafuture/playback/resume.dart';
import 'package:pilinarafuture/playback/source.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/playback/tracks.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    hide Subtitle;
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/session_lifetime.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/services/playback_diagnostics.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';
import 'package:pilinarafuture/services/thread_ripper/thread_ripper_manager.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/settings/controls.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/streams.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/connectivity_utils.dart';
import 'package:pilinarafuture/utils/danmaku_density_trend.dart';
import 'package:pilinarafuture/utils/extension/nested_scroll_ext.dart';
import 'package:pilinarafuture/utils/parse_int.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

class VideoDetailController extends ViewModel
    with SegmentPlaybackMixin, RetainedSession
    implements MiniPlayerSource, ProgressMarkers {
  /// 路由传参
  VideoDetailController(
    Map<Object?, Object?> arguments, {
    this.visitId,
    this._offline,
    PlPlayerController? player,
  }) : launch = VideoArguments.session(arguments),
       plPlayerController =
           player ?? (PlPlayerController.getInstance()..brightness.value = -1);

  final DownloadLibraryService? _offline;
  DownloadLibraryService get offline =>
      _offline ??
      (throw StateError('Offline playback requires a download library.'));
  int? visitId;
  final VideoArguments launch;
  Map<Object?, Object?> get args => launch.values;
  final _bvid = signal('');
  String get bvid => _bvid.peek();
  set bvid(String value) => _bvid.value = value;
  late int aid;
  late final Signal<int> cid;
  int? epId;
  int? seasonId;
  int? pgcType;
  late final String heroTag;

  MediaOwner? _mediaOwner;
  MediaOwner bindPlaylist(PlaylistControls controls) =>
      _mediaOwner ??= MediaOwner.video(heroTag, playlist: controls);

  void releaseMedia() {
    if (_mediaOwner case final owner?) PlPlayerController.releaseOwner(owner);
  }

  late final Signal<String> cover;

  // 视频类型 默认投稿视频
  late final VideoType videoType;
  @override
  late final isUgc = videoType == VideoType.ugc;
  VideoType? _actualVideoType;
  VideoIntroduction? _intro;
  T bindIntro<T extends VideoIntroduction>(T Function() build) {
    if (disposed) throw StateError('Closed playback session');
    if (_intro case final existing?) return existing as T;
    final intro = _intro = build();
    return intro..start();
  }

  PartIntroduction get ugcIntroCtr => _intro as PartIntroduction;
  SeriesIntroduction get pgcIntroCtr => _intro as SeriesIntroduction;

  @override
  bool get verticalSource => isVertical.peek();

  @override
  VideoIdentity? get videoIdentity => identifyVideo(
    videoType: videoType,
    bvid: bvid,
    cid: cid.peek(),
    epId: epId,
    seasonId: seasonId,
  );

  bool _inMiniPlayer = false;
  bool get isEnteringPip => _inMiniPlayer;

  @override
  void enterMiniPlayer() {
    _inMiniPlayer = true;
    _intro?.cancelTimer();
    if (_mediaOwner case final owner?) {
      PlPlayerController.setPlayCallBack(
        plPlayerController.play,
        playOwner: owner,
      );
    }
  }

  bool get _controlsPlayer =>
      _mediaOwner != null &&
      identical(PlPlayerController.playOwner, _mediaOwner);

  bool _savedOnExit = false;

  /// Save while the shared player still points at this video. A late release
  /// from an old overlay must never read the replacement's position.
  void saveBeforeLeaving() {
    if (_savedOnExit) return;
    _savedOnExit = true;
    final player = plPlayerController;
    if (!player.isLive &&
        player.isCurrentVideoSource(bvid: bvid, cid: cid.peek())) {
      playedTime = Duration(milliseconds: player.positionInMilliseconds);
    }
    if (isFileSource) cacheLocalProgress();
    saveWatchProgress();
  }

  @override
  void leaveMiniPlayer(MiniPlayerExit exit) {
    _inMiniPlayer = false;
    if (exit == MiniPlayerExit.restored) return;
    cancelBlockListener();
    stopSkipTimer();
    _intro?.cancelTimer();
    if (exit == MiniPlayerExit.cancelled) return;
    if (exit == MiniPlayerExit.closed && PlatformUtils.isAndroid) {
      ScreenBrightnessPlatform.instance.resetApplicationScreenBrightness();
    }
    final player = plPlayerController;
    saveBeforeLeaving();
    playerStatus = exit == MiniPlayerExit.preempted
        ? player.playerStatus
        : PlayerStatus.paused;
    if (!player.isLive &&
        (_controlsPlayer ||
            (PlPlayerController.playOwner == null &&
                player.matchesVideoSource(bvid: bvid, cid: cid.peek())))) {
      player.pause();
    }
    releaseMedia();
  }

  late bool isPlayAll;
  late SourceType sourceType;
  late BiliDownloadEntryInfo entry;
  @override
  late bool isFileSource;
  String get watchLaterTitle =>
      launch.folderTitle ?? tr('pages.video.medialist.view.text_5d2cb017');
  MediaQueue? _mediaQueue;
  ListOrder get listOrder => _mediaQueue?.window.value.order ?? ListOrder.asc;
  MediaRows get mediaList => _mediaQueue?.window.value.items ?? const [];

  // 三点菜单「应用内画中画」的触发入口，由视频页 State 绑定：
  // 小窗流程依赖页面的路由生命周期（pop 收起），controller 自身无法发起
  VoidCallback? onRequestInAppPip;

  // 当前挂着本 controller 一组 GlobalKey（videoPlayerKey/childKey/scrollKey/
  // listKey）的视频页 State。同一 controller 被两个驻栈页面共用时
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
  late int selectedTab;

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
  final _policy = PlaybackPolicy(autoplay: prefs.read(K.autoPlayEnable));
  EffectCleanup? _stopFullscreen;

  final videoPlayerKey = GlobalKey();
  final childKey = GlobalKey<MiniScaffoldState>();

  final PlPlayerController plPlayerController;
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
  int? _playInfoAccount;
  bool _initialProgressSelected = false;
  int _sourceRevision = 0;
  int get sourceRevision => _sourceRevision;
  Duration? playedTime;
  Object? _audioOrigin;
  Duration? _pendingAudioSyncPosition;

  void syncPositionFromAudio(Duration position) {
    if (_audioOrigin == null) return;
    playedTime = position;
    _pendingAudioSyncPosition = position;
    _playbackResume.cancel();
  }

  Duration? consumePendingAudioSyncPosition() {
    _audioOrigin = null;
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

  // 预设的解码格式
  late List<VideoDecodeFormatType> preferCodecs = prefs.preferCodecs;

  late final bool _openComment =
      args.containsKey(rootRpIdKey) || args.containsKey(replyPreviewKey);

  bool get showReply => isFileSource
      ? false
      : isUgc
      ? _openComment || plPlayerController.showVideoReply
      : plPlayerController.showBangumiReply;

  // The discussion follows this playback session through overlay changes.
  // Restoring a page reuses the list, offset, filters and outstanding drafts.
  RelatedVideos? _related;
  RelatedVideos get related {
    assert(!disposed);
    return _related ??= (RelatedVideos(bvid)..start());
  }

  void refreshRelated(String video) => _related?.switchTo(video);

  AiChatController? _chat;
  AiChatController bindChat(ChatPlayback playback) {
    if (disposed) throw StateError('Closed playback session');
    return _chat ??= (AiChatController(playback)..start());
  }

  void clearChat() => _chat?.clearMessages();

  VideoReplyController? _replies;
  VideoReplyController? get replies => _replies;

  VideoReplyController bindDiscussion(VideoDiscussion source) {
    if (disposed) throw StateError('Closed playback session');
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

  void animToTop() {
    scrollKey.currentState?.animToTop();
  }

  @pragma('vm:notify-debugger-on-exception')
  void _setVideoHeight() {
    try {
      var width = firstVideo.width;
      var height = firstVideo.height;
      if (width == null || height == null) {
        if (_intro is PartIntroduction) {
          final cid = this.cid.value;
          final part = ugcIntroCtr.videoDetail.value.pages?.firstWhereOrNull(
            (e) => e.cid == cid,
          );
          width = part?.dimension?.width;
          height = part?.dimension?.height;
          if (width == null || height == null) return;
        } else {
          return;
        }
      }
      final vertical = height > width;
      final changed = isVertical.peek() != vertical;
      isVertical.set(vertical, force: true);
      if (changed && isFullScreen && PlatformUtils.isMobile) {
        plPlayerController.changeOrientation(isVertical: vertical);
      }
    } catch (error, stack) {
      if (kDebugMode) Utils.reportError(error, stack);
    }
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
    if (blockConfig.enableBlock) {
      resetBlock();
      if (entry.segments case final list? when list.isNotEmpty) {
        final isPgc = entry.ep != null;
        if (isPgc
            ? blockConfig.enablePgcSkip
            : blockConfig.enableSponsorBlock) {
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
  void _onFullscreen(bool fullscreen) {
    _policy.cancelUpgrade();
    final player = plPlayerController;
    if (!fullscreen ||
        !ownsPlayback ||
        player.isLive ||
        isQuerying ||
        data.dash?.video?.isNotEmpty != true ||
        prefs.defaultVideoQaHalfScreen == null) {
      return;
    }
    final source = guardSource();
    final catalog = data;
    final account = activeAccounts.revision;
    final selected = currentVideoQa.peek()?.code;
    unawaited(
      _policy.upgrade(
        wifi: () => ConnectivityUtils.isWiFi,
        selected: selected,
        current: () =>
            source() &&
            !isQuerying &&
            identical(data, catalog) &&
            activeAccounts.revision == account &&
            player.isFullScreen.peek() &&
            currentVideoQa.peek()?.code == selected,
        available: (wifi) => catalog.findAvailableVideoQuality(
          wifi ? prefs.defaultVideoQa : prefs.defaultVideoQaCellular,
          blockedQualities: prefs.blockedVideoQualities,
        ),
        remember: (quality) => player.cacheVideoQa = quality,
        apply: (quality) {
          currentVideoQa.value = VideoQuality.fromCode(quality);
          updatePlayer(autoplay: player.playerStatus.isPlaying);
        },
      ),
    );
  }

  final clipExport = ClipExport();

  void selectVideoQuality(int? quality) {
    if (!ownsPlayback ||
        quality == null ||
        quality == currentVideoQa.peek()?.code ||
        data.dash?.video?.any((video) => video.id == quality) != true) {
      return;
    }
    final selected = VideoQuality.fromCode(quality);
    plPlayerController.cacheVideoQa = selected.code;
    currentVideoQa.value = selected;
    updatePlayer();
    SmartDialog.showToast(
      tr('pages.video.widgets.header_control.showtoast_deaa621e', [
        selected.desc,
      ]),
    );
    unawaited(_persistVideoQa(quality));
  }

  Future<void> _persistVideoQa(int quality) async {
    if (plPlayerController.tempPlayerConf) {
      return;
    }
    final StoredKey<int> key;
    if (!PlatformUtils.isMobile) {
      key = K.defaultVideoQa;
    } else if (!plPlayerController.isFullScreen.value &&
        prefs.defaultVideoQaHalfScreen != null) {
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
    if (!ownsPlayback) return;
    if (plPlayerController.isCurrentVideoSource(bvid: bvid, cid: cid.value)) {
      playedTime = plPlayerController.videoPlayerController?.state.position;
    }
    await playerInit();
  }

  /// 绑定或恢复播放器单例的重初始化兜底回调（供自动只听第三层恢复使用）。
  /// PlPlayerController 为全局单例，需在 初始化、从小窗恢复及 didPopNext 时重绑。
  void bindNeedsPlayerInit() {
    _savedOnExit = false;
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
  void initialize() {
    super.initialize();
    bindNeedsPlayerInit();

    videoType = launch.type;
    if (videoType == VideoType.pgc) {
      if (!isLoginVideo) {
        _actualVideoType = VideoType.ugc;
      }
    }

    bvid = launch.bvid;
    aid = launch.aid;
    cid = Signal<int>(launch.cid);
    epId = launch.episode;
    seasonId = launch.season;
    pgcType = launch.pgcType;
    heroTag = launch.heroTag;
    cover = Signal<String>(launch.cover);
    isVertical = Signal<bool>(launch.vertical);

    sourceType = launch.source;
    isFileSource = sourceType == SourceType.file;
    isPlayAll = sourceType != SourceType.normal && !isFileSource;
    if (isFileSource) {
      initFileSource(launch.entry);
    } else if (isPlayAll) {
      _mediaQueue = MediaQueue(
        account: () => activeAccounts.main,
        read: MediaPageReader(
          type: launch.mediaType,
          id: launch.mediaId ?? -1,
          sort: launch.sort ?? 1,
        ).call,
        current: () => _bvid.value,
        count: launch.count,
        initial: launch.descending ? ListOrder.desc : ListOrder.asc,
        continueAt: launch.anchor,
        withCurrent: launch.continuePlaying,
        failed: (error) => error.toast(),
      );
      unawaited(getMediaList());
    }

    selectedTab = prefs.read(K.defaultShowComment) || _openComment ? 1 : 0;

    if (PlatformUtils.isMobile) {
      _stopFullscreen = plPlayerController.isFullScreen.listenChanges(
        _onFullscreen,
      );
    }
  }

  Future<void> getMediaList() => _mediaQueue?.next() ?? Future.value();

  MediaQueue? get mediaQueue => _mediaQueue;

  Future<bool> _removeMedia(MediaListItemModel item) async {
    if (item.aid == null) return false;
    if (sourceType == SourceType.watchLater) {
      return (await removeFromWatchLater(aids: item.aid!)).isSuccess;
    }
    final res = await FavHttp.favVideo(
      resources: '${item.aid}:${item.type}',
      delIds: '${launch.mediaId}',
    );
    if (!disposed) {
      if (res.isSuccess) {
        SmartDialog.showToast(tr('pages.video.controller.showtoast_dca60869'));
      } else {
        res.toast();
      }
    }
    return res.isSuccess;
  }

  Future<void> showMediaListPanel(BuildContext context) async {
    final queue = _mediaQueue;
    if (queue == null) return;
    if (mediaList.isEmpty) {
      final current = guardSource();
      await queue.next();
      if (!current() ||
          !context.mounted ||
          ModalRoute.isCurrentOf(context) != true ||
          mediaList.isEmpty) {
        return;
      }
    }
    final editable =
        sourceType == SourceType.watchLater ||
        sourceType == SourceType.fav && launch.owned;
    final owner = activeAccounts.main;
    Widget panel() => MediaListPanel(
      queue: queue,
      panelTitle: watchLaterTitle,
      onChangeEpisode: ugcIntroCtr.onChangeEpisode,
      onReverse: () => queue.rotate(
        active: guardSource(),
        play: (item) => ugcIntroCtr.onChangeEpisode(item),
      ),
      onDelete: editable
          ? (item) {
              if (!disposed && identical(owner, activeAccounts.main)) {
                unawaited(queue.remove(item, () => _removeMedia(item)));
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
  SegmentPolicy get blockConfig => plPlayerController.blockConfig;
  @override
  Player? get player => plPlayerController.videoPlayerController;
  @override
  bool get isFullScreen => plPlayerController.isFullScreen.value;
  @override
  bool get autoPlay => _policy.autoplay;
  set autoPlay(bool value) => _policy.autoplay = value;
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
                onRemoveItem(item);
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
                  onRemoveItem(item);
                } else if (item is SegmentModel) {
                  onSkip(item);
                  onRemoveItem(item);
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

  /// Keep an action bound to the exact source even after A → B → A.
  bool Function() guardSource() {
    final revision = _sourceRevision;
    final id = cid.peek();
    final video = bvid;
    final owner = PlPlayerController.ownerRevision;
    return () =>
        revision == _sourceRevision &&
        owner == PlPlayerController.ownerRevision &&
        ownsPlayback &&
        cid.peek() == id &&
        bvid == video;
  }

  /// 播放器手动画质菜单使用：接口声明的画质列表中剔除用户屏蔽的档位，
  /// 底部控制栏弹窗与全屏「选择画质」共用
  List<FormatItem> get selectableVideoFormats {
    final formats = data.supportFormats;
    if (formats == null) return const [];
    final blocked = prefs.blockedVideoQualities;
    if (blocked.isEmpty) return formats;
    return formats.where((e) => !blocked.contains(e.quality)).toList();
  }

  Map<int, String> get qualityLabels => {
    for (final item in selectableVideoFormats)
      ?item.quality: item.newDesc ?? item.quality.toString(),
  };

  VideoItem findVideoByQa(int qa, {bool setCodecs = false}) {
    /// 根据currentVideoQa和currentDecodeFormats 重新设置videoUrl
    final allVideos = data.dash!.video!;
    final videoList = allVideos.where((i) => i.id == qa).toList();

    if (videoList.isEmpty) {
      // 目标画质没有对应流：兜底跳过被屏蔽的画质，全被屏蔽时才退回首个流
      final fallback = data.fallbackVideo(
        blockedQualities: prefs.blockedVideoQualities,
      );
      currentVideoQa.value = VideoQuality.fromCode(fallback.id);
      return fallback;
    }

    final currentCodes = currentDecodeFormats.codes;
    VideoItem? bestVideo;
    int bestIndex = preferCodecs.length;
    for (final video in videoList) {
      final codecs = video.codecs;
      if (codecs == null || codecs.isEmpty) continue;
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
  void updatePlayer({bool autoplay = true}) {
    final currentVideoQa = this.currentVideoQa.value;
    if (currentVideoQa == null) return;
    if (!ownsPlayback) return;
    _policy.cancelUpgrade();
    autoPlay = autoplay;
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

    final availableAudio = data.dash?.audio;
    if (currentAudioQa != null &&
        availableAudio != null &&
        availableAudio.isNotEmpty) {
      final firstAudio = availableAudio.firstWhere(
        (i) => i.id == currentAudioQa!.code,
        orElse: () => availableAudio.first,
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
    if (autoPlay ||
        (plPlayerController.preInitPlayer && !plPlayerController.processing) &&
            (isFileSource
                ? true
                : videoPlayerKey.currentState?.mounted == true)) {
      return playerInit(
        autoFullScreenFlag: autoFullScreenFlag && autoPlay,
      );
    }
    return null;
  }

  List<MediaTracks> _pgcBackupSources() {
    if ((_actualVideoType ?? videoType) != VideoType.pgc ||
        data.dash?.video?.isNotEmpty != true) {
      return const [];
    }

    final audio = data.dash?.audio?.firstWhereOrNull(
      (item) => item.id == currentAudioQa?.code,
    );
    return (
      video: videoUrl!,
      audio: audioUrl,
    ).backups(firstVideo.playUrls, audio?.playUrls ?? const []);
  }

  Future<void> playerInit({
    bool? autoplay,
    bool autoFullScreenFlag = false,
  }) async {
    if (!ownsPlayback) return;
    if (!isFileSource && (videoUrl == null || audioUrl == null)) {
      if (autoplay != null) autoPlay = autoplay;
      await queryVideoUrl(autoFullScreenFlag: autoFullScreenFlag);
      return;
    }
    final current = guardSource();

    if (isFileSource) {
      await _loadLocalPlaybackMeta();
    }
    if (!current()) return;
    final seek =
        _playbackResume.pendingTarget ??
        defaultST ??
        playedTime ??
        getFirstSegment();
    defaultST = null;

    cancelBlockListener();
    final loaded = await plPlayerController.setDataSource(
      isFileSource
          ? FileSource(
              dir: launch.directory,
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
      autoplay: autoplay ?? autoPlay,
      epid: isUgc ? null : epId,
      seasonId: isUgc ? null : seasonId,
      pgcType: isUgc ? null : pgcType,
      videoType: videoType,
      onInit: () {
        if (!current()) return;
        videoState.value = true;
        final output = plPlayerController.videoController;
        if (output != null && !firstFrame.value) {
          firstFrame.attach(output, current);
        }
        unawaited(_subtitleSession.restore());
      },
      width: firstVideo.width,
      height: firstVideo.height,
      volume: volume,
      autoFullScreenFlag: autoFullScreenFlag,
      rotate: _rotate,
    );

    if (!loaded || !current()) return;

    if (blockConfig.enableBlock) {
      initSkip();
    }
    if (plPlayerController.showDmChart &&
        (dmTrend.value == null || (isFileSource && dmTrend.value is Failure))) {
      unawaited(_getDmTrend());
    }
    if (!isFileSource) {
      if (vttSubtitlesIndex.value == -1) {
        unawaited(_queryPlayInfo());
      }

      if ((prefs.read(K.enableDmCount) ||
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
    if (_intro case final PartIntroduction intro) {
      final mid = intro.videoDetail.peek().owner?.mid;
      final contentKey = '$bvid-${cid.value}';
      final contentChanged = _authorSpeedContentKey != contentKey;
      _authorSpeedContentKey = contentKey;
      await plPlayerController.applyAuthorDefaultSpeed(
        mid,
        force: contentChanged,
      );
    } else if (!isUgc) {
      plPlayerController.resetAuthorDefaultSpeedToGlobal(force: false);
    }
  }

  bool Function()? _pendingQuery;
  bool get isQuerying => _pendingQuery?.call() ?? false;

  bool get ownsPlayback => !disposed && _controlsPlayer;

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
    _pendingQuery = null;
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
    if (!ownsPlayback || isQuerying) return;
    final source = guardSource();
    final accounts = activeAccounts.revision;
    bool valid() => source() && activeAccounts.revision == accounts;
    _pendingQuery = valid;
    bool current() => identical(_pendingQuery, valid) && valid();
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
      await _queryVideoUrl(
        fromReset,
        autoFullScreenFlag,
        reinitializePlayer,
        current,
      );
    } finally {
      if (identical(_pendingQuery, valid)) _pendingQuery = null;
    }
  }

  @pragma('vm:prefer-inline')
  Future<void> _queryVideoUrl(
    bool fromReset,
    bool autoFullScreenFlag,
    bool reinitializePlayer,
    bool Function() isCurrent,
  ) async {
    final recordingMid = activeAccounts.heartbeat.mid;
    final videoMid = activeAccounts.video.mid;
    final needsProfile =
        PlatformUtils.isMobile ||
        PlatformUtils.isLinux ||
        plPlayerController.cacheVideoQa == null;
    final network = await _policy.network(
      wifiOnly: PlatformUtils.isMobile && prefs.read(K.autoPlayWifiOnly),
      needsProfile: needsProfile,
      wifi: () => ConnectivityUtils.isWiFi,
      current: isCurrent,
    );
    if (!isCurrent()) return;

    if (blockConfig.enableSponsorBlock && isBlock && !fromReset) {
      querySponsorBlock(bvid: bvid, cid: cid.value);
    }
    if (network != null && needsProfile) {
      if (plPlayerController.cacheVideoQa == null) {
        plPlayerController
          ..cacheVideoQa = PlaybackPolicy.initialQuality(
            preferred: network
                ? prefs.defaultVideoQa
                : prefs.defaultVideoQaCellular,
            halfScreen: prefs.defaultVideoQaHalfScreen,
            fullscreen: plPlayerController.isFullScreen.peek(),
          )
          ..cacheAudioQa = network
              ? prefs.defaultAudioQa
              : prefs.defaultAudioQaCellular;
      }
      preferCodecs = network ? prefs.preferCodecs : prefs.preferCodecsCellular;
    }

    final proxyReady = ThreadRipperManager.I.warm();
    final playInfoFuture = _getPlayInfo();
    final streamTimer = Stopwatch()..start();
    playbackDiagnostics.record(.request, video: videoType);
    final LoadingState<PlayUrlModel> result;
    try {
      result = await _getVideoUrl(VideoQuality.hdrVivid.code);
    } catch (_) {
      playbackDiagnostics.record(
        .requestFailed,
        ms: streamTimer.elapsedMilliseconds,
      );
      rethrow;
    }
    playbackDiagnostics.record(
      result.isSuccess ? .addressReady : .addressFailed,
      ms: streamTimer.elapsedMilliseconds,
    );

    if (!isCurrent()) return;
    PlayInfoData? resumeInfo;
    if (result is Success &&
        !_initialProgressSelected &&
        recordingMid != videoMid &&
        defaultST == null &&
        !launch.hasProgress &&
        playedTime == null) {
      resumeInfo = (await playInfoFuture).dataOrNull;
      if (!isCurrent()) return;
    }

    if (result case Success(:final response)) {
      await proxyReady;
      if (!isCurrent()) return;
      if (response.dash != null) await _supplementVideoQualities(response);
      if (!isCurrent()) return;
      data = response;
      ThreadRipperManager.I.beginVideo();

      languages.value = data.language?.items;
      currLang.value = data.curLanguage;

      volume = data.volume;

      if (!_initialProgressSelected) {
        final progress = launch.takeProgress();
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

      if (!isUgc && !fromReset && blockConfig.enablePgcSkip) {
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
            videoUrl = concatenateParts(
              durl.map(
                (part) => (
                  url: VideoUtils.getCdnUrl(
                    part.playUrls,
                    isBangumi: !isUgc,
                    useThreadRipper: true,
                    totalSize: part.size,
                  ),
                  milliseconds: part.length,
                ),
              ),
            );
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
            if (blockConfig.enableSponsorBlock && segmentList.isNotEmpty) {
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
          autoPlay = false;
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
        blockedQualities: prefs.blockedVideoQualities,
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
        currentAudioQa = null;
      }
      // Thread Ripper：预加载其他清晰度的 init segment 与索引，
      // 画质切换可即时起播
      if (prefs.read(K.enableThreadRipper)) {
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
        if (blockConfig.enableSponsorBlock && segmentList.isNotEmpty) {
          // 等待播放器就绪
          WidgetsBinding.instance.addPostFrameCallback((_) {
            initSkip();
          });
        }
      }
    } else {
      autoPlay = false;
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
    final ownsSource = guardSource();
    bool current() =>
        ownsSource() &&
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

  ListSignal<Subtitle> get subtitles => _subtitleSession.tracks;
  final danmakuMaskController = DanmakuMaskController();
  final subtitleLibrary = SubtitleLibrary(
    body: subtitleSource.body,
    bytes: subtitleSource.bytes,
  );
  late final _subtitleSession = SubtitleSession(
    library: subtitleLibrary,
    output: _subtitleOutput,
    failed: (type) => SmartDialog.showToast(
      tr('pages.video.controller.showtoast_a961b880', [type]),
    ),
  );
  ReadonlySignal<int> get vttSubtitlesIndex => _subtitleSession.primary;
  ReadonlySignal<int> get vttSecondarySubtitlesIndex =>
      _subtitleSession.secondary;

  SubtitleOutput? _subtitleOutput() {
    if (!ownsPlayback) return null;
    final decoder = plPlayerController.videoPlayerController;
    if (decoder == null) return null;
    final current = guardSource();
    return (
      current: () =>
          current() &&
          identical(decoder, plPlayerController.videoPlayerController),
      write: (resolved, {required secondary}) {
        final track = resolved == null
            ? SubtitleTrack.no()
            : SubtitleTrack(
                resolved.uri,
                resolved.title,
                resolved.language,
                uri: true,
              );
        return secondary
            ? decoder.setSecondarySubtitleTrack(track)
            : decoder.setSubtitleTrack(track);
      },
    );
  }

  @override
  late final Signal<bool> showVP = signal(prefs.read(K.showViewPointsOverlay));
  @override
  late final ListSignal<ViewPointSegment> viewPointList = ListSignal(
    <ViewPointSegment>[],
  );

  ({List<SegmentItemModel> items, bool useBlockConfig, bool isBlockSource})?
  _resolveLocalSkipSegments(DownloadPlaybackMeta meta) {
    final clipInfo = meta.clipInfo;
    if (entry.ep != null &&
        blockConfig.enablePgcSkip &&
        clipInfo != null &&
        clipInfo.items.isNotEmpty) {
      return (
        items: clipInfo.toSegmentItemModels(),
        useBlockConfig: false,
        isBlockSource: false,
      );
    }
    final sponsorBlock = meta.sponsorBlock;
    if (blockConfig.enableSponsorBlock &&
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
      if (disposed || entry != localEntry || cid.value != localCid) return;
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
    _subtitleSession.beginDiscovery();
    final localEntry = entry;
    final localCid = cid.value;
    final validSubs = <Subtitle>[
      ...?entry.subtitles?.whereType<LocalSubtitle>().where(
        (sub) => File(sub.path).existsSync(),
      ),
    ];
    if (disposed || entry != localEntry || cid.value != localCid) return;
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

    if (disposed || entry != localEntry || cid.value != localCid) return;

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
        disposed ||
        entry != localEntry ||
        cid.value != localCid) {
      return;
    }

    validSubs.sort();
    legacyPaths.forEach(
      (track, file) =>
          subtitleLibrary.remember(track, SubtitleAsset.file(file)),
    );
    await _setSubtitle(validSubs);
  }

  Future<void> importSubtitle(String name, Future<SubtitleAsset> asset) async {
    final current = guardSource();
    final data = await asset;
    if (!current()) return;
    final track = Subtitle(
      id: null,
      lan: '',
      lanDoc: path.basenameWithoutExtension(name),
    );
    await _subtitleSession.add(track, data);
  }

  Future<void> setSubtitle(int index) => _subtitleSession.select(index);
  Future<void> setSecondarySubtitle(int index) =>
      _subtitleSession.select(index, secondary: true);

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
        steinEdgeInfo = EdgeInfoData.fromJson(
          res.data['data'] as Map<String, dynamic>,
        );
      } else {
        if (kDebugMode) {
          debugPrint('getSteinEdgeInfo error: ${res.data['message']}');
        }
      }
    } catch (e) {
      if (kDebugMode) debugPrint('getSteinEdgeInfo: $e');
    }
  }

  late final bool continuePlayingPart = prefs.read(K.continuePlayingPart);
  bool _partResumeChecked = false;
  bool _explicitStart = false;
  VoidCallback? _pendingPartResume;

  void onPartsLoaded() {
    final resume = _pendingPartResume;
    _pendingPartResume = null;
    resume?.call();
  }

  Future<bool> resumeLastPart(
    PartIntroduction intro,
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
    if (changed && cid.value == lastCid && ownsPlayback) {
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
    final revision = activeAccounts.revision;
    if (_playInfoAccount != revision) _playInfoFuture = null;
    _playInfoAccount = revision;
    return _playInfoFuture ??= VideoHttp.playInfo(
      bvid: bvid,
      cid: cid.value,
      seasonId: seasonId,
      epId: epId,
    ).catchError((Object e) => Failure(e.toString()));
  }

  Future<void> _queryPlayInfo() async {
    final source = guardSource();
    final requestedCid = cid.peek();
    final requestedBvid = bvid;
    final account = activeAccounts.revision;
    bool isCurrent() =>
        source() &&
        account == activeAccounts.revision &&
        plPlayerController.isCurrentVideoSource(
          bvid: requestedBvid,
          cid: requestedCid,
        );
    _subtitleSession.beginDiscovery();
    final res = await _getPlayInfo();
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
          _intro is PartIntroduction) {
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
        unawaited(_setSubtitle(sub));
      } else if (!activeAccounts.heartbeat.isLogin) {
        final res = await DmGrpc.dmView(aid, cid.value);
        if (!isCurrent()) return;
        if (res case Success(:final response)) {
          if (DmGrpc.dmViewToSubtitle(response) case final sub?
              when (sub.isNotEmpty)) {
            unawaited(_setSubtitle(sub));
          }
        } else {
          res.toast();
        }
      }
    }
  }

  Future<void> _setSubtitle(List<Subtitle> sub) => _subtitleSession.offer(
    sub,
    prefer: (first) async {
      final ai = first.isAi || first.lan.startsWith('ai');
      return switch (prefs.subtitlePreferenceV2) {
        .off => false,
        .on => true,
        .withoutAi => !ai,
        .auto => !ai || (PlatformUtils.isMobile && await _isMuted()),
      };
    },
  );

  Future<bool> _isMuted() async {
    try {
      return (await FlutterVolumeController.getVolume() ?? 0.0) <= 0;
    } catch (_) {
      return false;
    }
  }

  void updateMediaListHistory(int aid) {
    if (launch.sort != null) {
      VideoHttp.medialistHistory(
        desc: listOrder.isDesc ? 1 : 0,
        oid: aid,
        upperMid: launch.mediaId!,
      );
    }
  }

  void saveWatchProgress() {
    final clock = playedTime;
    final player = plPlayerController;
    if (clock == null || !player.enableHeart) return;
    if (player.playerStatus.isCompleted &&
        player.matchesVideoSource(bvid: bvid, cid: cid.peek())) {
      return;
    }
    unawaited(
      player.savePageProgress(
        video: ProgressVideo(
          aid: aid,
          bvid: bvid,
          cid: cid.peek(),
          episode: isUgc ? null : epId,
          season: isUgc ? null : seasonId,
          subtype: isUgc ? null : pgcType,
          type: videoType,
        ),
        resume: _playbackResume,
        position: clock,
        durationMs: data.timeLength,
      ),
    );
  }

  void _disposeOwnedResources() {
    _stopFullscreen?.call();
    _policy.cancelUpgrade();
    _mediaQueue?.close();
    _intro?.dispose();
    _intro = null;
    _related?.dispose();
    _related = null;
    _chat?.dispose();
    _chat = null;
    _replies?.dispose();
    _replies = null;
    firstFrame.dispose();
    endScreen.dismiss();
    closeSegments();
    _dmTrendTaskId++;
    _dmFetchTaskId++;
    cid.dispose();
    // 退出页面（小窗保留除外）：丢弃 Thread Ripper 会话与代理登记
    if (PlPlayerController.playOwner == null) ThreadRipperManager.I.endVideo();
    introScrollCtr?.dispose();
    introScrollCtr = null;
    _scrollCtr?.dispose();
    _scrollCtr = null;
    _subtitleSession.reset();
    _audioOrigin = null;
    _pendingAudioSyncPosition = null;
    danmakuMaskController.dispose();
  }

  @override
  void release() {
    _unbindNeedsPlayerInitIfOwned();
    try {
      if (_controlsPlayer && !plPlayerController.isCloseAll) {
        saveBeforeLeaving();
        plPlayerController.pause();
      }
      releaseMedia();
      _disposeOwnedResources();
    } finally {
      plPlayerController.dispose();
      super.release();
    }
  }

  void onReset({bool isStein = false}) {
    firstFrame.finish();
    endScreen.reset();
    if (isFileSource) {
      cacheLocalProgress();
    }

    playedTime = null;
    _audioOrigin = null;
    _pendingAudioSyncPosition = null;
    _sourceRevision++;
    _partResumeChecked = true;
    _pendingPartResume = null;
    _pendingQuery = null;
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
    _subtitleSession.reset();

    if (plPlayerController.showViewPoints) {
      viewPointList.clear();
    }
    // 小窗模式保留播放进度上下文，不重置跳过片段（上游无小窗概念，条件来自本 fork）
    if (!isEnteringPip && blockConfig.enableBlock) {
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

  @override
  late final Signal<LoadingState<List<double>>?> dmTrend =
      Signal<LoadingState<List<double>>?>(null);
  @override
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
    bool shouldCancel() => taskId != _dmFetchTaskId || disposed;
    final durationMs =
        data.timeLength ?? plPlayerController.durationInMilliseconds;
    final future =
        DanmakuDensityTrend.fetchAll(
          read: (cid, index) =>
              plPlayerController.segments.read(cid, index, retain: false),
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
    if (elems == null || disposed || cid.value != requestCid) return;
    dmCount.value = elems.length;
  }

  Future<void> ensureDmCount() async {
    if (!disposed &&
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
        disposed ||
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
      final data = PbpData.fromJson(json as Map<String, dynamic>);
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
    final title = _intro?.videoDetail.peek().title;
    final routed = plPlayerController.isFullScreen.value || showVideoSheet;
    final child = NoteListPage(
      oid: aid,
      enableSlide: !routed,
      isStein: graphVersion != null,
      title: title,
    );
    if (routed) {
      showVideoBottomSheet(
        context,
        child: plPlayerController.darkVideoPage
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

  @pragma('vm:notify-debugger-on-exception')
  bool onSkipSegment() {
    try {
      if (blockConfig.enableBlock) {
        if (listData.lastOrNull case final SegmentModel item) {
          onSkip(item);
          onRemoveItem(item);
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
      id = safeToInt(launch.mediaId);
      extraId = sourceType.extraId;
      from = sourceType.playlistSource!;
    } else if (_intro case final PartIntroduction intro) {
      id = intro.videoDetail.peek().ugcSeason?.id;
      if (id != null) {
        extraId = 8;
        from = PlaylistSource.MEDIA_LIST;
      }
    }
    _pendingAudioSyncPosition = null;
    final origin = _audioOrigin = autoPlay ? Object() : null;
    openAudio(
      itemType: 1,
      id: id,
      oid: aid,
      subId: [cid.value],
      from: from,
      heroTag: origin != null ? heroTag : null,
      origin: origin == null
          ? null
          : (
              volume: volume,
              position: (position) {
                if (identical(origin, _audioOrigin)) {
                  syncPositionFromAudio(position);
                }
              },
            ),
      start: playedTime,
      audioUrl: audioUrl,
      extraId: extraId,
    );
  }

  Future<void> editPlayUrl(BuildContext context) async {
    final version = _sourceRevision;
    final result = await editStreamAddresses(
      context,
      video: videoUrl ?? '',
      audio: audioUrl ?? '',
    );
    if (!context.mounted ||
        disposed ||
        version != _sourceRevision ||
        result == null) {
      return;
    }
    videoUrl = result.video;
    audioUrl = result.audio;
    await playerInit();
  }

  ThemeData get theme => appTheme.theme;

  @pragma('vm:notify-debugger-on-exception')
  Future<void> onCast() async {
    SmartDialog.showLoading<void>();
    final res = await VideoHttp.tvPlayUrl(
      cid: cid.value,
      objectId: epId ?? aid,
      playurlType: epId != null ? 2 : 1,
      qn: currentVideoQa.value?.code,
    );
    SmartDialog.dismiss<void>();
    if (res case Success(:final response)) {
      final first = response.durl?.firstOrNull;
      if (first == null || first.playUrls.isEmpty) {
        SmartDialog.showToast(tr('pages.video.controller.showtoast_8c330995'));
        return;
      }
      final url = VideoUtils.getCdnUrl(first.playUrls, isBangumi: !isUgc);

      final title = _intro?.videoDetail.peek().title;
      nav.open<void>(RouteId.dlna, parameters: {'url': url, 'title': ?title});
    } else {
      res.toast();
    }
  }
}
