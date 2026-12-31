import 'dart:async' show Timer, StreamSubscription;
import 'dart:convert' show jsonDecode;
import 'dart:math' as math;

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kReleaseMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/widgets/dialog/report.dart';
import 'package:pilinarafuture/common/widgets/flutter/text_field/controller.dart';
import 'package:pilinarafuture/common/widgets/image/platform_image.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/live/domain/room_rules.dart';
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
import 'package:pilinarafuture/models_new/live/live_dm_info/data.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/medal.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/uinfo_medal.dart';
import 'package:pilinarafuture/models_new/live/live_room_info_h5/data.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/codec.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/data.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/stream.dart';
import 'package:pilinarafuture/models_new/live/live_superchat/item.dart';
import 'package:pilinarafuture/models_new/live/room_board.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/pages/fans_medal/controller.dart';
import 'package:pilinarafuture/pages/live_room/send_danmaku/view.dart';
import 'package:pilinarafuture/pages/video/widgets/header_control.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/data_source.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/service_locator.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/tcp/live.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/connectivity_utils.dart';
import 'package:pilinarafuture/utils/danmaku_utils.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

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

class LiveRoomController extends GetxController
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
    if (startTrace) _startRoomHeartbeat();
    _startLiveTimeTimer();
    if (startDM) startLiveMsgStream();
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

  /// 退休小窗保活的旧直播 controller：清理定时器、弹幕流、点赞防抖与粉丝牌 controller
  void disposeAfterPip() {
    isInPipMode.value = false;
    _unbindNeedsPlayerInitIfOwned();
    stopService();
    _flushLikes();
    danmakuController = null;
    Get.delete<FansMedalController>(tag: heroTag);
  }

  @override
  void onInit() {
    super.onInit();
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
    if (videoUrl == null) {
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
    plPlayerController.isLive = true;

    return plPlayerController
        .setDataSource(
          NetworkSource(videoSource: videoUrl!, audioSource: null),
          isLive: true,
          autoplay: autoplay,
          isVertical: isPortrait.value,
          autoFullScreenFlag: autoFullScreenFlag,
          roomId: roomId,
        )
        .then((_) async {
          if (!autoplay) {
            return;
          }
          final isActuallyPlaying =
              plPlayerController.videoPlayerController?.state.playing == true;
          if (!isActuallyPlaying) {
            await plPlayerController.play();
          }
        });
  }

  Future<void> queryLiveUrl({bool autoFullScreenFlag = false}) async {
    currentQn.value ??= .fromCode(
      await ConnectivityUtils.isWiFi
          ? Pref.liveQuality
          : Pref.liveQualityCellular,
    );
    final res = await LiveHttp.liveRoomInfo(
      roomId: roomId,
      qn: currentQn.value!.code,
      onlyAudio: plPlayerController.onlyPlayAudio.value,
    );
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
      if (playurl == null) {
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
      stream = playurl.stream;
      _initStreamIndex();
      await Future.wait([
        ?initLiveUrl(
          streamIndex: streamIndex,
          formatIndex: formatIndex,
          codecIndex: codecIndex,
          liveUrlIndex: liveUrlIndex,
        ),
        if (!isLoaded.value && isMainLogin) _fetchBlockRules(),
      ]);

      // 置于 initLiveUrl 之后：恢复场景的首次拉取靠该标志让 playerInit 跳过
      // 数据源重建，完成后清零，切换路线/画质才会真正重建数据源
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

  // 拉取成功前为 null（含小窗恢复后的重拉窗口期），使用处需判空
  List<Stream>? stream;
  int streamIndex = 0;
  int formatIndex = 0;
  int codecIndex = 0;
  int liveUrlIndex = 0;

  void _initStreamIndex() {
    final pref = Pref.liveStream;
    if (pref != null) {
      try {
        final String protocolName = pref[0];
        final String formatName = pref[1];
        final String codecName = pref[2];
        for (var (i, s) in stream!.indexed) {
          if (s.protocolName == protocolName) {
            streamIndex = i;
            for (var (j, f) in s.format.indexed) {
              if (f.formatName == formatName) {
                formatIndex = j;
                for (var (k, c) in f.codec.indexed) {
                  if (c.codecName == codecName) {
                    codecIndex = k;
                    return;
                  }
                }
              }
            }
          }
        }
      } catch (_) {}
    }
  }

  Future<void>? initLiveUrl({
    int streamIndex = 0,
    int formatIndex = 0,
    int codecIndex = 0,
    int liveUrlIndex = 0,
  }) {
    this.streamIndex = streamIndex;
    this.formatIndex = formatIndex;
    this.codecIndex = codecIndex;
    this.liveUrlIndex = liveUrlIndex;

    final CodecItem item = stream!
        .getOrFirst(streamIndex)
        .format
        .getOrFirst(formatIndex)
        .codec
        .getOrFirst(codecIndex);
    acceptQnList = item.acceptQn;
    // 以服务端返回的码率为准
    currentQn.value = item.currentQn;
    videoUrl = VideoUtils.getLiveCdnUrl(item, index: liveUrlIndex);
    return playerInit()?.whenComplete(_startSizeSub);
  }

  // 直播投屏时，优先选择 HLS 协议的播放地址，且不使用 AV1 编码
  // 实测发现http_stream协议在投屏时会报版权问题，导致无法播放，HLS协议则没有这个问题
  String? _preferredCastUrl() {
    final stream = this.stream;
    if (stream == null) {
      return null;
    }
    final currentCastUrl = _currentCastUrl();
    if (currentCastUrl != null) {
      return currentCastUrl;
    }

    final candidates = <({String url, int score})>[];
    for (final streamItem in stream) {
      final protocolName = streamItem.protocolName?.toLowerCase() ?? '';
      for (final formatItem in streamItem.format) {
        final formatName = formatItem.formatName?.toLowerCase() ?? '';
        for (final codecItem in formatItem.codec) {
          final codecName = codecItem.codecName?.toLowerCase() ?? '';
          for (final urlInfo in codecItem.urlInfo.indexed) {
            final url = VideoUtils.getLiveCdnUrl(codecItem, index: urlInfo.$1);
            final lowerUrl = url.toLowerCase();
            final isHls =
                protocolName.contains('hls') || lowerUrl.contains('.m3u8');
            if (!isHls) {
              continue;
            }
            var score = 0;
            if (formatName.contains('ts')) {
              score += 40;
            }
            if (formatName.contains('fmp4')) {
              score += 20;
            }
            if (codecName.contains('avc') || codecName.contains('h264')) {
              score += 30;
            }
            if (codecName.contains('hevc') || codecName.contains('h265')) {
              score -= 20;
            }
            if (codecName.contains('av1')) {
              score -= 30;
            }
            if (codecItem.currentQn == currentQn.value) {
              score += 10;
            }
            if (urlInfo.$1 == liveUrlIndex) {
              score += 5;
            }
            candidates.add((url: url, score: score));
          }
        }
      }
    }
    if (candidates.isEmpty) {
      return null;
    }
    candidates.sort((a, b) => b.score.compareTo(a.score));
    return candidates.first.url;
  }

  String? _currentCastUrl() {
    final streamItem = stream!.getOrFirst(streamIndex);
    final formatItem = streamItem.format.getOrFirst(formatIndex);
    final codecItem = formatItem.codec.getOrFirst(codecIndex);
    final url = VideoUtils.getLiveCdnUrl(codecItem, index: liveUrlIndex);
    final protocolName = streamItem.protocolName?.toLowerCase() ?? '';
    final codecName = codecItem.codecName?.toLowerCase() ?? '';
    final lowerUrl = url.toLowerCase();
    final isHls = protocolName.contains('hls') || lowerUrl.contains('.m3u8');
    if (!isHls || codecName.contains('av1')) {
      return null;
    }
    return url;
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
        if (isControllerClosed) return;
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
      if (isControllerClosed) return;
      if (result case Success(:final response)) {
        viewers.value = [...response.item?.take(3) ?? const []];
      }
    });
    final revision = viewsRevision;
    await optional(() async {
      final result = await LiveHttp.roomBoard(RoomBoard.views, id, anchor);
      if (!isControllerClosed && revision == viewsRevision) {
        views.value = [...result.entries];
      }
    });
  }

  Future<void> queryLiveInfoH5() async {
    final res = await LiveHttp.liveRoomInfoH5(roomId: roomId);
    if (res case Success(:final response)) {
      if (isControllerClosed) return;
      roomInfoH5.value = response;
      likes.value = response.likes;
      if (response.roomInfo?.uid case final anchor?) {
        _loadHeader(response.roomInfo?.roomId ?? roomId, anchor);
      }
      title.value = response.roomInfo?.title ?? '';
      watchedShow.value = response.watchedShow?.textLarge;
      videoPlayerServiceHandler?.onVideoDetailChange(response, roomId, heroTag);
    } else {
      res.toast();
    }
  }

  Future<void> onCast() async {
    final currentUrl = videoUrl;
    final url = _preferredCastUrl() ?? currentUrl;
    if (url == null || url.isEmpty) {
      SmartDialog.showToast(
        tr('pages.live_room.controller.showtoast_b4b36ca9'),
      );
      return;
    }
    final castTitle = title.value.isNotEmpty ? title.value : null;
    await nav.open(RouteId.dlna, parameters: {'url': url, 'title': ?castTitle});
  }

  void _showDialog(String title) {
    showDialog(
      context: Get.context!,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        actions: [
          TextButton(
            onPressed: () => finishRoute(dialogContext),
            child: Text(
              tr('pages.live_room.controller.text_3fd47edc'),
              style: TextStyle(color: appTheme.theme.colorScheme.outline),
            ),
          ),
          TextButton(
            onPressed: () {
              if (plPlayerController.isDesktopPip) {
                plPlayerController.exitDesktopPip();
              }
              Get
                ..back()
                ..back();
            },
            child: Text(tr('pages.live_room.controller.text_498e1d59')),
          ),
        ],
      ),
    );
  }

  final _heartbeatOwner = Object();

  void _startRoomHeartbeat() {
    final upId = ruid;
    if (!isClosed && heartbeat.isLogin && upId != null) {
      LiveHttp.startLiveHeartbeat(roomId, upId, owner: _heartbeatOwner);
    }
  }

  @override
  void onClose() {
    if (!isInPipMode.value) {
      _unbindNeedsPlayerInitIfOwned();
      stopService();
    }
    super.onClose();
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

  void onSendDanmaku([bool fromEmote = false]) {
    if (kReleaseMode && !isMainLogin) {
      toastNotLogin();
      return;
    }
    getUserMedal();
    Get.key.currentState!.push(
      PublishRoute(
        barrierColor: Colors.transparent,
        pageBuilder: (context, animation, secondaryAnimation) {
          return Theme(
            data: appTheme.darkTheme,
            child: LiveSendDmPanel(
              liveRoomController: this,
              items: savedDanmaku,
              autofocus: !fromEmote,
              panelType: fromEmote ? .emoji : .none,
              onSave: (msg) {
                if (msg.isEmpty) {
                  savedDanmaku?.clear();
                  savedDanmaku = null;
                } else {
                  savedDanmaku = msg.toList();
                }
              },
            ),
          );
        },
        transitionDuration: fromEmote
            ? const Duration(milliseconds: 400)
            : PlatformUtils.isDesktop
            ? const Duration(milliseconds: 350)
            : const Duration(milliseconds: 400),
      ),
    );
  }

  void onAtUser(DanmakuMsg item) {
    savedDanmaku = [
      RichTextItem.fromStart(
        '@${item.name} ',
        rawText: item.extra.mid.toString(),
        type: .at,
        id: item.extra.id.toString(),
      ),
    ];
    onSendDanmaku();
  }

  void reportSC(SuperChatItem item) {
    if (!isMainLogin) {
      toastNotLogin();
      return;
    }
    autoWrapReportDialog(
      Get.context!,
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
