import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/lists.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show MainListReply;
import 'package:pilinarafuture/pages/common/reply/fold/reply_fold_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/reply_controller.dart';
import 'package:pilinarafuture/routes/_session/main-reply/input.dart';

class MainReplyController extends ReplyController<MainListReply>
    with BaseReplyFoldMixin<MainListReply>, ReplyFoldMixin {
  MainReplyController(ReplySubject input)
    : oid = input.oid,
      replyType = input.replyType,
      playback = input.playback;

  @override
  final int oid;
  @override
  final int replyType;
  @override
  final ReplyPlayback? playback;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  Future<LoadingState<MainListReply>> customGetData() => replyLists.mainList(
    token: pageRead.token,
    type: replyType,
    oid: oid,
    mode: mode,
    offset: nextOffset,
  );
}
