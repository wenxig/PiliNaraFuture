import 'dart:async' show Timer, StreamSubscription;
import 'dart:math' as math;

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:screen_brightness_platform_interface/screen_brightness_platform_interface.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/dialog/report.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/live/application/medals.dart';
import 'package:pilinarafuture/features/live/application/messages.dart';
import 'package:pilinarafuture/features/live/application/tuning.dart';
import 'package:pilinarafuture/features/live/data/decoder.dart';
import 'package:pilinarafuture/features/live/data/medals.dart';
import 'package:pilinarafuture/features/live/data/socket.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/features/live/domain/room_rules.dart';
import 'package:pilinarafuture/features/live/domain/variant.dart';
import 'package:pilinarafuture/features/live/presentation/chat_draft.dart';
import 'package:pilinarafuture/features/live/presentation/chat_feed.dart';
import 'package:pilinarafuture/features/people/data/relationships.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/models/common/super_chat_type.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models_new/live/live_contribution_rank/item.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/medal.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/uinfo_medal.dart';
import 'package:pilinarafuture/models_new/live/live_room_info_h5/data.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/data.dart';
import 'package:pilinarafuture/models_new/live/live_superchat/item.dart';
import 'package:pilinarafuture/models_new/live/room_board.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/playback/metadata.dart';
import 'package:pilinarafuture/playback/mini_player.dart';
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/source.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/session_lifetime.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/chat_overlay.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/streams.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/connectivity_utils.dart';
import 'package:pilinarafuture/utils/danmaku_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

part 'package:pilinarafuture/pages/live_room/controller_mixin/block.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/data.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/dm.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/dm_stream.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/like.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/medal.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/sc.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/size.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/time.dart';

class LiveRoomController extends ViewModel
    with
        _LiveDataMixin,
        _LiveSCMixin,
        _LiveTimeMixin,
        _LiveMedalMixin,
        _LiveBlockMixin,
        _LiveDMMixin,
        _LiveDMStreamMixin,
        _LiveSizeMixin,
        _LiveLikeMixin,
        RetainedSession
    implements LiveMiniPlayerSource {
  LiveRoomController(this.heroTag, this.roomId, {this.fromPip = false});
  @override
  final String heroTag;
  late final MediaOwner mediaOwner = MediaOwner.live(
    heroTag,
    controls: (
      toggleDanmaku: toggleDanmaku,
      refresh: queryLiveUrl,
    ),
  );
  final bool fromPip;

  @override
  int roomId;
  int? liveStatus;
  @override
  late final PlPlayerController plPlayerController =
      PlPlayerController.getInstance(
        isLive: true,
      );

  // 三点菜单「应用内画中画」的触发入口，由直播页 State 绑定：
  // 小窗流程依赖页面的路由生命周期（pop 收起），controller 自身无法发起
  VoidCallback? onRequestInAppPip;

  /// 直播页能否被 pop：页面 popScope 的 canPop 与三点菜单小窗入口共用
  bool get canPopPage =>
      !plPlayerController.isFullScreen.value &&
      !plPlayerController.isDesktopPip;

  void startService({bool startTrace = true, bool startDM = true}) {
    if (!ownsPlayback) return;
    if (startTrace) _startRoomHeartbeat();
    _startLiveTimeTimer();
    if (startDM) startLiveMsgStream();
  }

  @override
  bool get verticalSource => plPlayerController.isVertical;

  @override
  void enterMiniPlayer() => startLiveMsgStream();

  @override
  void leaveMiniPlayer(MiniPlayerExit exit) {
    if (exit == MiniPlayerExit.cancelled) return;
    if (exit == MiniPlayerExit.restored && ownsPlayback) return;
    if (exit == MiniPlayerExit.closed) isPlaying = false;
    if (ownsPlayback && !plPlayerController.isCloseAll) {
      if (PlatformUtils.isAndroid && exit == MiniPlayerExit.closed) {
        ScreenBrightnessPlatform.instance.resetApplicationScreenBrightness();
      }
      plPlayerController.pause();
    }
    _yieldPlayback();
  }

  void _yieldPlayback() {
    _tuning.cancel();
    _stopSizeSub();
    _unbindNeedsPlayerInitIfOwned();
    PlPlayerController.releaseOwner(mediaOwner);
    stopService();
  }

  void stopService({bool stopTrace = true, bool stopDM = true}) {
    if (stopTrace) {
      _traceRequested = false;
      LiveHttp.cancelLiveHeartbeat(owner: _heartbeatOwner);
    }
    _stopLiveTimeTimer();
    if (stopDM) stopLiveMsgStream();
  }

  late final PlayerInitCallback _needsPlayerInitCallback =
      _handleNeedsPlayerInit;

  Future<void> _handleNeedsPlayerInit() => queryLiveUrl();

  @override
  bool get ownsPlayback =>
      !disposed && identical(PlPlayerController.playOwner, mediaOwner);

  void claimPlayer() {
    if (disposed) return;
    PlPlayerController.setPlayCallBack(
      plPlayerController.play,
      playOwner: mediaOwner,
    );
    plPlayerController.onNeedsPlayerInit = _needsPlayerInitCallback;
    if (_needsRoomRefresh) _refreshAccount();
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
    _detachRoles = activeAccounts.listenRoles({
      .main,
      .heartbeat,
      .video,
    }, _rolesChanged);
    claimPlayer();
    if (fromPip) {
      isPortrait.value = plPlayerController.isVertical;
      _startSizeSub();
      isLoaded.value = true;
    }
    queryLiveUrl(autoFullScreenFlag: !fromPip, reusePlayer: fromPip);
    queryLiveInfoH5();
    if (heartbeat.isLogin && !prefs.read(K.historyPause)) {
      VideoHttp.roomEntryAction(roomId: roomId);
    }
  }

  VoidCallback? _detachRoles;
  int _playRevision = 0;
  bool _needsRoomRefresh = false;
  bool _traceRequested = false;

  void _rolesChanged(Set<AccountType> roles) {
    if (disposed) return;
    final main = roles.contains(AccountType.main);
    final trace = roles.contains(AccountType.heartbeat);
    if (main || roles.contains(AccountType.video)) {
      _playRevision++;
      _tuning.cancel();
      if (ownsPlayback && !isLoaded.peek()) queryLiveUrl();
    }
    if (!main && !trace) return;
    final restartChat = _chatRequested;
    stopLiveMsgStream();
    chat.reset();
    superChatMsg.clear();
    fsSC.value = null;
    if (ownsPlayback) danmakuController?.clear();
    if (main) {
      _mainRevision++;
      _stopLiveLikeTimer();
      likeClickTime.value = 0;
      _rules.reset();
      _resetMedal();
      chatDraft.reset();
      relation.value = null;
      _needsRoomRefresh = true;
      if (ownsPlayback) _refreshAccount();
    }
    if (trace) {
      LiveHttp.cancelLiveHeartbeat(owner: _heartbeatOwner);
      if (_traceRequested) _startRoomHeartbeat();
    }
    if (restartChat && ownsPlayback) startLiveMsgStream();
  }

  void _refreshAccount() {
    _needsRoomRefresh = false;
    if (isMainLogin && isLoaded.peek()) _fetchBlockRules();
    queryLiveInfoH5();
  }

  Future<void> recoverPlayer({required bool autoplay}) {
    if (videoUrl == null) return queryLiveUrl(autoplay: autoplay);
    return _openPlayer(autoplay: autoplay);
  }

  Future<void> _openPlayer({
    bool autoplay = true,
    bool autoFullScreenFlag = false,
  }) async {
    if (!ownsPlayback || videoUrl == null) return;
    _stopSizeSub();
    final ready = await plPlayerController.setDataSource(
      NetworkSource(videoSource: videoUrl!, audioSource: null),
      isLive: true,
      autoplay: autoplay,
      isVertical: isPortrait.value,
      autoFullScreenFlag: autoFullScreenFlag,
      roomId: roomId,
    );
    if (ready && ownsPlayback) _startSizeSub();
  }

  late final _tuning = RoomTuning(
    owner: () =>
        ownsPlayback ? (PlPlayerController.ownerRevision, _playRevision) : null,
    initial: PlatformUtils.isMobile || PlatformUtils.isLinux
        ? null
        : LiveQuality.fromCode(prefs.liveQuality),
    defaultQuality: () async => LiveQuality.fromCode(
      await ConnectivityUtils.isWiFi
          ? prefs.liveQuality
          : prefs.liveQualityCellular,
    ),
    load: (quality) => LiveHttp.liveRoomInfo(
      roomId: roomId,
      qn: quality,
      onlyAudio: plPlayerController.onlyPlayAudio.peek(),
    ),
  );

  ReadonlySignal<LiveQuality?> get currentQn => _tuning.quality;
  List<LiveQuality> get acceptQnList => sources?.track.acceptQn ?? const [];

  Future<void> queryLiveUrl({
    bool autoFullScreenFlag = false,
    bool autoplay = true,
    bool reusePlayer = false,
    LiveQuality? choose,
  }) => _tuning.refresh(
    choose: choose,
    apply: (res, current) async {
      if (res case Success(:final response)) {
        if (response.liveStatus != 1) {
          if (response.liveStatus == 0 || response.liveStatus == 2) {
            _initUnstartedRoom(response);
          } else {
            _showDialog('当前直播间未开播');
          }
          return;
        }
        final playurl = response.playurlInfo?.playurl;
        final variant = playurl == null
            ? null
            : LiveVariant.select(
                playurl.stream,
                preference: prefs.stored(K.liveStream),
                node: sources?.path.node ?? 0,
              );
        if (variant == null) {
          _showDialog('无法获取播放地址');
          return;
        }

        // uid
        ruid = response.uid;

        // roomId
        if (response.roomId case final roomId?) {
          this.roomId = roomId;
        }

        // live time
        liveTime.value = response.liveTime;
        _startLiveTimeTimer();
        _startRoomHeartbeat();
        isPortrait.value = response.isPortrait ?? false;
        _select(variant);
        await Future.wait([
          if (!reusePlayer)
            _openPlayer(
              autoplay: autoplay,
              autoFullScreenFlag: autoFullScreenFlag,
            ),
          if (!isLoaded.value && isMainLogin) _fetchBlockRules(),
        ]);

        if (!current()) return;
        isUnstartedRoom.value = false;
        isLoaded.value = true;
      } else {
        _showDialog(res.toString());
      }
    },
  );

  // live_status == 2 是 B 站侧的「轮播中」（轮播 UP 的投稿），同样没有 playurl_info；
  // 本应用不解析轮播视频，只拿它当未开播聊天室，仅在文案上区分。
  bool get isRoundRoom => liveStatus == 2;

  void _initUnstartedRoom(RoomPlayInfoData response) {
    if (isUnstartedRoom.value) {
      return;
    }
    liveStatus = response.liveStatus;
    isUnstartedRoom.value = true;
    ruid = response.uid;
    if (response.roomId case final roomId?) {
      this.roomId = roomId;
    }
    _startRoomHeartbeat();
    if (!isLoaded.value && isMainLogin) {
      _fetchBlockRules();
    }
    startLiveMsgStream();
    isLoaded.value = true;
  }

  LiveVariant? sources;

  Future<void>? selectStream(LiveVariant snapshot, StreamPath path) {
    if (!ownsPlayback || !identical(snapshot, sources)) return null;
    final next = snapshot.at(path);
    if (next == null || next.path == snapshot.path) return null;
    if (next.preference case final names?) prefs.write(K.liveStream.to(names));
    _tuning.cancel();
    _select(next);
    return _openPlayer();
  }

  void _select(LiveVariant selection) {
    sources = selection;
    videoUrl = selection.url(prefs.stored(K.liveCdnUrl));
    _tuning.confirm(selection.track.currentQn);
  }

  final relation = Signal<int?>(null);
  final viewers = ListSignal(<LiveContributionRankItem>[]);

  int _headerRevision = 0;
  Future<void> _loadHeader(int id, int anchor) async {
    final header = _headerRevision;
    Future<void> optional(Future<void> Function() load) async {
      try {
        await load();
      } catch (error, stack) {
        if (kDebugMode) Utils.reportError(error, stack);
      }
    }

    if (isMainLogin && mid != anchor) {
      optional(() async {
        final result = await activeRelationships.read(anchor);
        if (disposed || header != _headerRevision) return;
        if (result case Success(:final response)) {
          relation.value = response.attribute;
        }
      });
    }
    optional(() async {
      final result = await LiveHttp.liveContributionRank(
        ruid: anchor,
        roomId: id,
        page: 1,
        type: .online_rank,
      );
      if (disposed || header != _headerRevision) return;
      if (result case Success(:final response)) {
        viewers.value = [...response.item?.take(3) ?? const []];
      }
    });
    final revision = viewsRevision;
    await optional(() async {
      final result = await LiveHttp.roomBoard(RoomBoard.views, id, anchor);
      if (!disposed && header == _headerRevision && revision == viewsRevision) {
        views.value = [...result.entries];
      }
    });
  }

  Future<void> queryLiveInfoH5() async {
    final header = ++_headerRevision;
    final owner = _mainRevision;
    final before = (_likesRevision, _watchedRevision, _titleRevision);
    final res = await LiveHttp.liveRoomInfoH5(roomId: roomId);
    if (disposed || header != _headerRevision || owner != _mainRevision) return;
    if (res case Success(:final response)) {
      roomInfoH5.value = response;
      if (before.$1 == _likesRevision) likes.value = response.likes;
      if (response.roomInfo?.uid case final anchor?) {
        _loadHeader(response.roomInfo?.roomId ?? roomId, anchor);
      }
      if (before.$3 == _titleRevision) {
        title.value = response.roomInfo?.title ?? '';
      }
      if (before.$2 == _watchedRevision) {
        watchedShow.value = response.watchedShow?.textLarge;
      }
      mediaSystem?.controls.publish(mediaOwner.roomTrack(response, roomId));
    } else {
      res.toast();
    }
  }

  Future<void> onCast() async {
    final currentUrl = videoUrl;
    final url = sources?.cast(prefs.stored(K.liveCdnUrl)) ?? currentUrl;
    if (url == null || url.isEmpty) {
      SmartDialog.showToast(
        tr('pages.live_room.controller.showtoast_b4b36ca9'),
      );
      return;
    }
    final castTitle = title.value.isNotEmpty ? title.value : null;
    await nav.open<void>(
      RouteId.dlna,
      parameters: {'url': url, 'title': ?castTitle},
    );
  }

  ValueChanged<String>? onIssue;

  void _showDialog(String title) {
    if (disposed) return;
    if (onIssue case final show?) {
      show(title);
    } else {
      SmartDialog.showToast(title);
    }
  }

  final _heartbeatOwner = Object();

  void _startRoomHeartbeat() {
    _traceRequested = true;
    final upId = ruid;
    if (ownsPlayback && heartbeat.isLogin && upId != null) {
      LiveHttp.startLiveHeartbeat(roomId, upId, owner: _heartbeatOwner);
    }
  }

  @override
  void release() {
    _detachRoles?.call();
    _detachRoles = null;
    onIssue = null;
    onRequestInAppPip = null;
    try {
      _yieldPlayback();
      super.release();
    } finally {
      plPlayerController.dispose();
    }
  }

  // 修改画质
  Future<void>? changeQn(LiveQuality qn) {
    if (!ownsPlayback || currentQn.value == qn) {
      return null;
    }
    return queryLiveUrl(choose: qn);
  }

  void toastNotLogin() {
    SmartDialog.showToast(tr('pages.live_room.controller.showtoast_14a2c5dc'));
  }

  void reportSC(BuildContext context, SuperChatItem item) {
    if (!isMainLogin) {
      toastNotLogin();
      return;
    }
    autoWrapReportDialog(
      context,
      ReportOptions.liveDanmakuReport,
      withContent: ReportOptions.liveDanmakuReportCheck,
      contentRequired: ReportOptions.liveDanmakuReportCheck,
      (reasonType, reasonDesc, banUid) {
        return LiveHttp.superChatReport(
          id: item.id,
          roomId: roomId,
          uid: item.uid,
          msg: item.message,
          reason: ReportOptions.liveDanmakuReport['']![reasonType]!,
          ts: item.ts,
          token: item.token,
        );
      },
    );
  }

  void toggleDanmaku() {
    final newVal = !plPlayerController.enableShowLiveDanmaku.peek();
    plPlayerController.enableShowLiveDanmaku.value = newVal;
    if (!plPlayerController.tempPlayerConf) {
      prefs.write(K.enableShowLiveDanmaku.to(newVal));
    }
  }
}
