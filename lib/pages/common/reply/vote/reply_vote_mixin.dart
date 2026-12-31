import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show MainListReply, VoteCard, ReplyInfo;
import 'package:pilinarafuture/presentation/page_model.dart';

mixin ReplyVoteMixin on ListPageModel<MainListReply, ReplyInfo> {
  VoteCard? voteCard;

  @override
  bool customHandleResponse(bool isRefresh, Success<MainListReply> response) {
    if (isRefresh) {
      final res = response.response;
      if (res.hasVoteCard()) {
        voteCard = res.voteCard;
      }
    }
    return super.customHandleResponse(isRefresh, response);
  }

  @override
  Future<void> onRefresh() {
    voteCard = null;
    return super.onRefresh();
  }
}
