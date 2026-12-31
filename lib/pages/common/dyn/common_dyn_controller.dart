import 'package:fixnum/fixnum.dart' show Int64;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart';
import 'package:pilinarafuture/grpc/reply.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/reply/fold/reply_fold_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/reply_controller.dart';
import 'package:pilinarafuture/pages/common/reply/vote/reply_vote_mixin.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/reply_scheme_helper.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

mixin DynReplyLocateMixin on MainReplyLocateMixin {
  Int64? targetSecondRpId; // jump

  @override
  void onAnimRootReply(ReplyInfo rootReply) {
    if (commentId(args[secondRpIdKey]?.toString()) case final secondRpId?) {
      args.remove(rootRpIdKey);
      targetRootRpId = rootRpId;
      targetSecondRpId = secondRpId;
    } else {
      super.onAnimRootReply(rootReply);
    }
  }
}

abstract class CommonDynController extends ReplyController<MainListReply>
    with ReplyVoteMixin, BaseReplyFoldMixin<MainListReply>, ReplyFoldMixin {
  CommonDynController({super.count});

  MentionItem? get mentionItem => null;

  late final Signal<bool> showTitle = signal(false);

  late final horizontalPreview = Pref.horizontalPreview;
  late final List<double> ratio = Pref.dynamicDetailRatio;

  late final showDynActionBar = Pref.showDynActionBar;

  @override
  Future<LoadingState<MainListReply>> customGetData() => ReplyGrpc.mainList(
    type: replyType,
    oid: oid,
    rpid: rootRpId,
    mode: mode,
    offset: nextOffset,
  );
}
