import 'package:fixnum/fixnum.dart' show Int64;
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show MainListReply, ReplyInfo;
import 'package:pilinarafuture/grpc/reply.dart';
import 'package:pilinarafuture/http/loading_state.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/reply/fold/reply_fold_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/reply_controller.dart';
import 'package:pilinarafuture/pages/common/reply/vote/reply_vote_mixin.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/reply_reply/view.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/widgets.dart' show BoxConstraints, WidgetsBinding;
import 'package:easy_debounce/easy_throttle.dart';
import 'package:get/get.dart';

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
  });
  late final isPugv = videoCtr.videoType == .pugv;

  @override
  int get oid => isPugv ? videoCtr.epId! : videoCtr.aid;

  @override
  int get replyType => videoCtr.videoType.replyType;

  final String heroTag;
  late final videoCtr = Get.find<VideoDetailController>(tag: heroTag);

  // 是否正在进入应用内小窗
  bool isEnteringPip = false;

  MentionItem? get mentionItem {
    if (videoCtr.isUgc) {
      try {
        return videoCtr.ugcIntroCtr.videoDetail.value.owner?.mentionItem;
      } catch (_) {
        if (kDebugMode) rethrow;
      }
    }
    return null;
  }

  @override
  dynamic get sourceId => IdUtils.av2bv(videoCtr.aid);

  @override
  void onAnimRootReply(ReplyInfo rootReply) {
    if (commentId(args[secondRpIdKey]?.toString()) case final secondRpId?) {
      clearTargetRootRpId();
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _openReply(rootReply, secondRpId),
      );
    } else {
      super.onAnimRootReply(rootReply);
    }
  }

  void replyReply(ReplyInfo replyItem, int? id) =>
      _openReply(replyItem, id == null ? null : Int64(id));

  void _openReply(ReplyInfo replyItem, Int64? id) {
    EasyThrottle.throttle('replyReply', const Duration(milliseconds: 500), () {
      videoCtr.childKey.currentState?.showBottomSheet(
        constraints: const BoxConstraints(),
        (context) => VideoReplyReplyPanel(
          id: id,
          oid: replyItem.oid.toInt(),
          rpid: replyItem.id,
          firstFloor: replyItem.replyControl.isNote ? null : replyItem,
          replyType: videoCtr.videoType.replyType,
          isVideoDetail: true,
          isNested: videoCtr.scrollKey.currentContext != null,
          heroTag: heroTag,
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
    if (isEnteringPip) {
      return;
    }
    super.onClose();
  }
}
