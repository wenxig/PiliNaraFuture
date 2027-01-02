import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/models_new/msg/msg_like_detail/card.dart';
import 'package:pilinarafuture/models_new/msg/msg_like_detail/data.dart';
import 'package:pilinarafuture/models_new/msg/msg_like_detail/item.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/routes/_session/msg-like-detail/input.dart';

class LikeDetailController
    extends ListPageModel<MsgLikeDetailData, MsgLikeDetailItem> {
  LikeDetailController(LikeDetail input)
    : cardId = input.cardId,
      uri = input.uri,
      counts = input.counts;

  final String cardId;
  final String? uri;
  final int counts;

  int lastMid = 0;

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  MsgLikeDetailCard? card;

  @override
  List<MsgLikeDetailItem>? getDataList(MsgLikeDetailData response) {
    card = response.card;
    final items = response.items;
    if (items?.lastOrNull?.user?.mid case final mid?) {
      lastMid = mid;
    }
    return items;
  }

  @override
  void checkIsEnd(int length) {
    if (length >= counts) {
      isEnd = true;
    }
  }

  @override
  Future<void> onRefresh() {
    lastMid = 0;
    return super.onRefresh();
  }

  @override
  Future<LoadingState<MsgLikeDetailData>> customGetData() =>
      MsgHttp.msgLikeDetail(cardId: cardId, pn: page, lastMid: lastMid);
}
