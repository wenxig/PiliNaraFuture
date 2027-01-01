import 'dart:async' show Timer, StreamSubscription;
import 'dart:convert' show jsonDecode;
import 'dart:math' as math;

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/dialog/report.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/live/application/medals.dart';
import 'package:pilinarafuture/features/live/application/messages.dart';
import 'package:pilinarafuture/features/live/data/medals.dart';
import 'package:pilinarafuture/features/live/data/socket.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/features/live/domain/room_rules.dart';
import 'package:pilinarafuture/features/live/domain/variant.dart';
import 'package:pilinarafuture/features/live/presentation/chat_draft.dart';
import 'package:pilinarafuture/features/people/data/relationships.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/super_chat_type.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models_new/live/live_contribution_rank/item.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/danmaku_msg.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/live_emote.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/medal.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/uinfo_medal.dart';
import 'package:pilinarafuture/models_new/live/live_room_info_h5/data.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/data.dart';
import 'package:pilinarafuture/models_new/live/live_superchat/item.dart';
import 'package:pilinarafuture/models_new/live/room_board.dart';
import 'package:pilinarafuture/pages/video/widgets/header_control.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/playback/metadata.dart';
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/source.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/connectivity_utils.dart';
import 'package:pilinarafuture/utils/danmaku_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';

part 'package:pilinarafuture/pages/live_room/controller_mixin/block.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/data.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/dm.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/dm_stream.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/dm_trim.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/like.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/medal.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/sc.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/size.dart';
part 'package:pilinarafuture/pages/live_room/controller_mixin/time.dart';

const int _kMaxChatCount = 500;
const int _kTrimCount = _kMaxChatCount + 50;
const int _kSafeTrimIndex = 200;

class LiveRoomController extends ViewModel
    with
        _LiveDataMixin,
        _LiveSCMixin,
        _LiveTimeMixin,
        _LiveMedalMixin,
        _LiveBlockMixin,
        _LiveDMMixin,
        _LiveDMTrimMixin,
        _LiveDMStreamMixin,
        _LiveSizeMixin,
        _LiveLikeMixin {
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
  bool isReturningFromPip = false;
  int? liveStatus;
  @override
  late PlPlayerController plPlayerController = PlPlayerController.getInstance(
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
    if (disposed) return;
    if (startTrace) _startRoomHeartbeat();
    _startLiveTimeTimer();
    if (startDM) startLiveMsgStream();
  }

  void yieldPlayback() {
    _playRequest++;
    _stopSizeSub();
    _unbindNeedsPlayerInitIfOwned();
    PlPlayerController.releaseOwner(mediaOwner);
    stopService();
  }

  void stopService({bool stopTrace = true, bool stopDM = true}) {
    if (stopTrace) LiveHttp.cancelLiveHeartbeat(owner: _heartbeatOwner);
    _stopLiveTimeTimer();
    if (stopDM) stopLiveMsgStream();
  }

  late final PlayerInitCallback _needsPlayerInitCallback =
      _handleNeedsPlayerInit;

  Future<void> _handleNeedsPlayerInit() => queryLiveUrl();

  /// 绑定或恢复播放器单例的重初始化兜底回调（供自动只听与直播恢复使用）。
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
  void initialize() {
    super.initialize();
    bindNeedsPlayerInit();

    // 直接透传构造函数传入的 fromPip 标志，因为它在 view.dart 中已经经过了校验
    isReturningFromPip = fromPip;

    final Future<void> urlFuture;
    if (isReturningFromPip) {
      isPortrait.value = plPlayerController.isVertical;
      _startSizeSub();
      isLoaded.value = true;
      // 播放器无需重建，但 stream/ruid/liveTime 等元数据随旧 controller 丢失，
      // 必须重新拉取；playerInit 会因 isReturningFromPip 跳过数据源初始化
      urlFuture = queryLiveUrl();
    } else {
      urlFuture = queryLiveUrl(autoFullScreenFlag: true);
    }
    Future.wait([urlFuture, queryLiveInfoH5()]);
    if (heartbeat.isLogin && !Pref.historyPause) {
      VideoHttp.roomEntryAction(roomId: roomId);
    }
  }

  Future<void>? playerInit({
    bool autoplay = true,
    bool autoFullScreenFlag = false,
  }) {
    if (disposed || videoUrl == null) {
      return null;
    }
    // 如果是从小窗返回，播放器已在播放，跳过初始化
    if (isReturningFromPip) {
      return null;
    }

    // 当前引用已失效时，重新取得单例并持有一次引用。
    if (!identical(plPlayerController, PlPlayerController.instance)) {
      plPlayerController = PlPlayerController.getInstance(isLive: true);
    }

    // 确保播放器处于直播模式
    return plPlayerController.setDataSource(
      NetworkSource(videoSource: videoUrl!, audioSource: null),
      isLive: true,
      autoplay: autoplay,
      isVertical: isPortrait.value,
      autoFullScreenFlag: autoFullScreenFlag,
      roomId: roomId,
    );
  }

  int _playRequest = 0;
  Future<void> queryLiveUrl({bool autoFullScreenFlag = false}) async {
    if (disposed) return;
    final request = ++_playRequest;
    bool current() => !disposed && request == _playRequest;

    currentQn.value ??= .fromCode(
      await ConnectivityUtils.isWiFi
          ? Pref.liveQuality
          : Pref.liveQualityCellular,
    );
    if (!current()) return;
    final res = await LiveHttp.liveRoomInfo(
      roomId: roomId,
      qn: currentQn.value!.code,
      onlyAudio: plPlayerController.onlyPlayAudio.value,
    );
    if (!current()) return;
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
              preference: Pref.liveStream,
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
      await Future.wait([
        ?_applyStream(variant, autoFullScreenFlag: autoFullScreenFlag),
        if (!isLoaded.value && isMainLogin) _fetchBlockRules(),
      ]);

      // 置于 _applyStream 之后：恢复场景的首次拉取靠该标志让 playerInit 跳过
      // 数据源重建，完成后清零，切换路线/画质才会真正重建数据源
      if (!current()) return;
      isReturningFromPip = false;
      isUnstartedRoom.value = false;
      isLoaded.value = true;
    } else {
      _showDialog(res.toString());
    }
  }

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
    if (disposed || !identical(snapshot, sources)) return null;
    final next = snapshot.at(path);
    if (next == null || next.path == snapshot.path) return null;
    if (next.preference case final names?) prefs.write(K.liveStream.to(names));
    _playRequest++;
    return _applyStream(next);
  }

  Future<void>? _applyStream(
    LiveVariant selection, {
    bool autoFullScreenFlag = false,
  }) {
    sources = selection;
    acceptQnList = selection.track.acceptQn;
    currentQn.value = selection.track.currentQn;
    videoUrl = selection.url(Pref.liveCdnUrl);
    return playerInit(autoFullScreenFlag: autoFullScreenFlag)?.whenComplete(() {
      if (identical(sources, selection)) _startSizeSub();
    });
  }

  final relation = Signal<int?>(null);
  final viewers = ListSignal(<LiveContributionRankItem>[]);

  Future<void> _loadHeader(int id, int anchor) async {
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
        if (disposed) return;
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
      if (disposed) return;
      if (result case Success(:final response)) {
        viewers.value = [...response.item?.take(3) ?? const []];
      }
    });
    final revision = viewsRevision;
    await optional(() async {
      final result = await LiveHttp.roomBoard(RoomBoard.views, id, anchor);
      if (!disposed && revision == viewsRevision) {
        views.value = [...result.entries];
      }
    });
  }

  Future<void> queryLiveInfoH5() async {
    final res = await LiveHttp.liveRoomInfoH5(roomId: roomId);
    if (disposed) return;
    if (res case Success(:final response)) {
      roomInfoH5.value = response;
      likes.value = response.likes;
      if (response.roomInfo?.uid case final anchor?) {
        _loadHeader(response.roomInfo?.roomId ?? roomId, anchor);
      }
      title.value = response.roomInfo?.title ?? '';
      watchedShow.value = response.watchedShow?.textLarge;
      mediaSystem?.controls.publish(mediaOwner.roomTrack(response, roomId));
    } else {
      res.toast();
    }
  }

  Future<void> onCast() async {
    final currentUrl = videoUrl;
    final url = sources?.cast(Pref.liveCdnUrl) ?? currentUrl;
    if (url == null || url.isEmpty) {
      SmartDialog.showToast(
        tr('pages.live_room.controller.showtoast_b4b36ca9'),
      );
      return;
    }
    final castTitle = title.value.isNotEmpty ? title.value : null;
    await nav.open(RouteId.dlna, parameters: {'url': url, 'title': ?castTitle});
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
    final upId = ruid;
    if (!disposed && heartbeat.isLogin && upId != null) {
      LiveHttp.startLiveHeartbeat(roomId, upId, owner: _heartbeatOwner);
    }
  }

  @override
  void release() {
    onIssue = null;
    onRequestInAppPip = null;
    yieldPlayback();
    super.release();
  }

  // 修改画质
  Future<void>? changeQn(LiveQuality qn) {
    if (currentQn.value == qn) {
      return null;
    }
    currentQn.value = qn;
    return queryLiveUrl();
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
