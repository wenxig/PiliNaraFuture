import 'package:fixnum/fixnum.dart' show Int64;

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/lists.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/reply/fold/reply_fold_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/reply_controller.dart';
import 'package:pilinarafuture/pages/common/reply/vote/reply_vote_mixin.dart';
import 'package:pilinarafuture/settings/display.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

mixin DynReplyLocateMixin on MainReplyLocateMixin {
  Int64? targetSecondRpId; // jump

  @override
  void onAnimRootReply(ReplyInfo rootReply) {
    if (startAt.secondary case final secondRpId?) {
      targetRootRpId = rootRpId;
      targetSecondRpId = secondRpId;
    } else {
      super.onAnimRootReply(rootReply);
    }
  }
}

abstract class CommonDynController extends ReplyController<MainListReply>
    with ReplyVoteMixin, BaseReplyFoldMixin<MainListReply>, ReplyFoldMixin {
  CommonDynController({super.count, super.startAt});

  MentionItem? get mentionItem => null;

  late final Signal<bool> showTitle = signal(false);

  late final horizontalPreview = prefs.read(K.horizontalPreview);
  late final List<double> ratio = prefs.dynamicDetailRatio;

  late final showDynActionBar = prefs.read(K.showDynActionBar);

  @override
  Future<LoadingState<MainListReply>> customGetData() => replyLists.mainList(
    token: pageRead.token,
    type: replyType,
    oid: oid,
    rpid: rootRpId,
    mode: mode,
    offset: nextOffset,
  );
}
