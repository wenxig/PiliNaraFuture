import 'package:easy_debounce/easy_throttle.dart';
import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/widgets.dart'
    show BoxConstraints, GlobalKey, WidgetsBinding;
import 'package:get/get.dart';

import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show MainListReply, ReplyInfo;
import 'package:pilinarafuture/grpc/reply.dart';
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/reply/fold/reply_fold_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/reply_controller.dart';
import 'package:pilinarafuture/pages/common/reply/vote/reply_vote_mixin.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/reply_reply/view.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

class VideoReplyController extends ReplyController<MainListReply>
    with
        ReplyVoteMixin,
        GetSingleTickerProviderStateMixin,
        ReplyLocateMixin,
        MainReplyLocateMixin,
        BaseReplyFoldMixin<MainListReply>,
        ReplyFoldMixin {
  VideoReplyController({
    required this.heroTag,
    this.standalone,
    super.startAt,
  });
  // 独立面板没有详情页播放器，楼中楼由面板自己的 MiniScaffold 承载。
  final ({int aid, GlobalKey<MiniScaffoldState> sheetKey})? standalone;
  int get aid => standalone?.aid ?? videoCtr.aid;
  VideoType get videoType => standalone == null ? videoCtr.videoType : .ugc;
  late final isPugv = videoType == .pugv;

  @override
  int get oid => isPugv ? videoCtr.epId! : aid;

  // Course moderation still uses the original video endpoint subject.
  @override
  int get pinSubject => aid;

  @override
  int get replyType => videoType.replyType;

  final String heroTag;
  late final videoCtr = Get.find<VideoDetailController>(tag: heroTag);

  // 是否正在进入应用内小窗
  bool isEnteringPip = false;
  bool _resourcesDisposed = false;
  int _pendingStaleRouteDeletes = 0;

  /// Pop 收起动画未结束即被新页面复用时，标记即将到达的旧路由延迟删除。
  void expectStaleRouteDelete() {
    _pendingStaleRouteDeletes++;
  }

  /// 退休小窗保活的旧评论 controller：路由 pop 时 onClose 因 isEnteringPip
  /// 跳过了清理，小窗关闭或被抢占后在此补执行资源释放。
  void disposeAfterPip() {
    isEnteringPip = false;
    _pendingStaleRouteDeletes = 0;
    if (_resourcesDisposed) return;
    _resourcesDisposed = true;
    super.onClose();
  }

  MentionItem? get mentionItem {
    if (standalone == null && videoCtr.isUgc) {
      try {
        return videoCtr.ugcIntroCtr.videoDetail.value.owner?.mentionItem;
      } catch (_) {
        if (kDebugMode) rethrow;
      }
    }
    return null;
  }

  @override
  dynamic get sourceId => IdUtils.av2bv(aid);

  late VideoReplyPreview? _preview = startAt.preview;

  @override
  ReplySortType get prefSortType =>
      _preview != null ? ReplySortType.hot : super.prefSortType;

  @override
  Future<void> queryData([bool isRefresh = true]) async {
    if (isLoading) return;
    final preview = isRefresh ? _preview : null;
    await super.queryData(isRefresh);
    if (preview == null || isClosed || !identical(preview, _preview)) return;
    _preview = null;
    if (preview.mid == null || preview.text.trim().isEmpty) return;

    // 无评论 ID 时先展示首屏，再最多补查两页热评。
    final video = aid;
    for (var attempt = 0; attempt < 3; attempt++) {
      if (isClosed || aid != video || isLoading) return;
      final rows = loadingState.value.dataOrNull;
      if (rows == null) return;
      final match = preview.locate(rows);
      if (match != null) {
        onAnimRootReply(match);
        loadingState.notifyMutation();
        return;
      }
      if (isEnd || attempt == 2 || nextOffset == null || foldCard != null) {
        return;
      }
      final previousPage = page;
      await super.queryData(false);
      if (page == previousPage) return;
    }
  }

  @override
  void onAnimRootReply(ReplyInfo rootReply) {
    if (startAt.secondary case final secondRpId?) {
      clearTargetRootRpId();
      WidgetsBinding.instance.addPostFrameCallback(
        (_) {
          if (!isClosed) _openReply(rootReply, secondRpId);
        },
      );
    } else {
      targetRootRpId = rootReply.id;
    }
  }

  (int, int, ReplyPlayback)? _playback;

  @override
  ReplyPlayback? get playback {
    if (standalone != null || isClosed) return null;
    final video = videoCtr;
    final current = video.aid;
    final part = video.cid.peek();
    final cached = _playback;
    if (cached != null && cached.$1 == current && cached.$2 == part) {
      return cached.$3;
    }
    final controls = ReplyPlayback(
      active: () =>
          !isClosed &&
          !video.isClosed &&
          video.aid == current &&
          video.cid.peek() == part,
      durationMs: () =>
          video.timeLength ?? video.plPlayerController.durationInMilliseconds,
      position: () =>
          video.playedTime ??
          Duration(milliseconds: video.currPosInMilliseconds),
      seek: video.seekTo,
      capture: () => video.player?.screenshot(),
    );
    _playback = (current, part, controls);
    return controls;
  }

  ReplyShare shareReply() {
    if (standalone != null || isClosed) return const ReplyShare(video: true);
    if (videoType == VideoType.pgc || videoType == VideoType.pugv) {
      final intro = videoCtr.pgcIntroCtr;
      final info = intro.pgcItem;
      final cid = intro.cid.peek();
      final episode = intro.episodes.where((e) => e.cid == cid).firstOrNull;
      return ReplyShare(
        enterUri: 'bilibili://pgc/season/ep/${intro.epId}',
        cover: episode?.cover,
        title:
            episode?.shareCopy ??
            '${info.title} ${episode?.showTitle ?? episode?.longTitle ?? ''}'
                .trimRight(),
        publishedAt: episode?.pubTime,
        author: info.upInfo?.uname,
      );
    }
    final intro = videoCtr.ugcIntroCtr;
    final info = intro.videoDetail.peek();
    final cid = intro.cid.peek();
    final index = info.pages?.indexWhere((page) => page.cid == cid) ?? -1;
    return ReplyShare(
      video: true,
      part: index < 0 ? 1 : index + 1,
      cover: info.pic,
      title: info.title,
      publishedAt: info.pubdate,
      author: info.owner?.name,
    );
  }

  void replyReply(ReplyInfo replyItem, int? id) =>
      _openReply(replyItem, id == null ? null : Int64(id));

  void _openReply(ReplyInfo replyItem, Int64? id) {
    EasyThrottle.throttle('replyReply', const Duration(milliseconds: 500), () {
      (standalone?.sheetKey ?? videoCtr.childKey).currentState?.showBottomSheet(
        constraints: const BoxConstraints(),
        (context) => VideoReplyReplyPanel(
          id: id,
          oid: replyItem.oid.toInt(),
          rpid: replyItem.id,
          firstFloor: replyItem.replyControl.isNote ? null : replyItem,
          replyType: videoType.replyType,
          isVideoDetail: true,
          isNested:
              standalone == null && videoCtr.scrollKey.currentContext != null,
          playback: playback,
          share: shareReply,
          upMid: upMid,
        ),
      );
    });
  }

  @override
  Future<LoadingState<MainListReply>> customGetData() => ReplyGrpc.mainList(
    oid: oid,
    rpid: rootRpId,
    type: replyType,
    mode: mode,
    offset: nextOffset,
    intro: () => intro,
  );

  @override
  void onClose() {
    if (kDebugMode) {
      print(
        '[PiliNaraFuture] VideoReplyController onClose called, isEnteringPip: $isEnteringPip',
      );
    }
    if (_pendingStaleRouteDeletes > 0) {
      _pendingStaleRouteDeletes--;
      $reopenLifeCycle();
      return;
    }
    if (isEnteringPip || _resourcesDisposed) {
      return;
    }
    _resourcesDisposed = true;
    super.onClose();
  }
}
