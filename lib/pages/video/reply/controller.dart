import 'package:easy_debounce/easy_throttle.dart';
import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter/widgets.dart' show BoxConstraints, WidgetsBinding;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/features/replies/presentation/video.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show MainListReply, ReplyInfo;
import 'package:pilinarafuture/grpc/reply.dart';
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/reply/fold/reply_fold_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/reply_controller.dart';
import 'package:pilinarafuture/pages/common/reply/vote/reply_vote_mixin.dart';
import 'package:pilinarafuture/pages/video/reply_reply/view.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

class VideoReplyController extends ReplyController<MainListReply>
    with
        ReplyVoteMixin,
        MainReplyLocateMixin,
        BaseReplyFoldMixin<MainListReply>,
        ReplyFoldMixin {
  VideoReplyController(this.discussion, {super.startAt});
  final VideoDiscussion discussion;
  int get aid => discussion.aid;
  @override
  int get oid => discussion.subject;

  // Course moderation still uses the original video endpoint subject.
  @override
  int get pinSubject => aid;

  @override
  int get replyType => discussion.videoType.replyType;

  MentionItem? get mentionItem => discussion.mentionItem;

  @override
  dynamic get sourceId => IdUtils.av2bv(aid);

  late VideoReplyPreview? _preview = startAt.preview;
  int _revision = 0;
  @override
  Int64? get rootRpId => _revision == 0 ? super.rootRpId : null;

  /// A pending request is not an unopened tab. Replace the former and keep
  /// the latter lazy. Navigation anchors belong only to the initial video.
  Future<void> switchSubject() async {
    if (disposed) return;
    final loaded = isLoading || loadingState.peek() is! Loading;
    _revision++;
    _preview = null;
    clearTargetRootRpId();
    hasUpTop = false;
    upMid = null;
    intro = null;
    count.value = -1;
    if (loaded) await onReload();
  }

  @override
  ReplySortType get prefSortType =>
      _preview != null ? ReplySortType.hot : super.prefSortType;

  @override
  Future<void> queryData([bool isRefresh = true]) async {
    if (isLoading) return pageRead.pending!;
    final revision = _revision;
    final preview = isRefresh ? _preview : null;
    await super.queryData(isRefresh);
    if (preview == null ||
        disposed ||
        revision != _revision ||
        !identical(preview, _preview)) {
      return;
    }
    _preview = null;
    if (preview.mid == null || preview.text.trim().isEmpty) return;

    // 无评论 ID 时先展示首屏，再最多补查两页热评。
    final video = aid;
    for (var attempt = 0; attempt < 3; attempt++) {
      if (disposed || revision != _revision || aid != video || isLoading) {
        return;
      }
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
    final revision = _revision;
    if (startAt.secondary case final secondRpId? when revision == 0) {
      clearTargetRootRpId();
      WidgetsBinding.instance.addPostFrameCallback(
        (_) {
          if (!disposed && revision == _revision) {
            _openReply(rootReply, secondRpId);
          }
        },
      );
    } else {
      targetRootRpId = rootReply.id;
    }
  }

  @override
  ReplyPlayback? get playback => disposed ? null : discussion.playback;
  ReplyShare shareReply() =>
      disposed ? const ReplyShare(video: true) : discussion.share();

  void replyReply(ReplyInfo replyItem, int? id) =>
      _openReply(replyItem, id == null ? null : Int64(id));

  void _openReply(ReplyInfo replyItem, Int64? id) {
    EasyThrottle.throttle('replyReply', const Duration(milliseconds: 500), () {
      discussion.sheetKey.currentState?.showBottomSheet(
        constraints: const BoxConstraints(),
        (context) => VideoReplyReplyPanel(
          id: id,
          oid: replyItem.oid.toInt(),
          rpid: replyItem.id,
          firstFloor: replyItem.replyControl.isNote ? null : replyItem,
          replyType: replyType,
          isVideoDetail: true,
          isNested: discussion.nested,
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
}
