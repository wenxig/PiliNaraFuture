import 'package:collection/collection.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/lists.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show FoldCard, MainListReply, MixedCard, ReplyInfo;
import 'package:pilinarafuture/pages/common/reply/reply_controller.dart';
import 'package:pilinarafuture/state/signals.dart';

mixin BaseReplyFoldMixin<R> on ReplyController<R> {
  FoldCard? foldCard;
  Map<Int64, ReplyInfo>? get removedReply => null;

  void getFoldCard(List<MixedCard> mixedCards) {
    if (mixedCards.isNotEmpty) {
      foldCard = mixedCards.firstWhereOrNull((e) => e.type == .FOLD)?.fold;
    }
  }

  Future<void> loadFoldList({bool toast = true}) => pageRead.run((
    attempt,
  ) async {
    try {
      final card = foldCard;
      if (card == null) return;
      final res = await replyLists.foldList(
        removed: removedReply,
        token: attempt.token,
        oid: oid,
        type: replyType,
        upMid: upMid?.toInt(),
        pagination: card.foldPagination,
      );
      if (disposed || !attempt.current || !identical(foldCard, card)) return;
      if (res case Success(:final response)) {
        foldCard = null;
        deduplicateReplies(response.replies, isRefresh: false);
        count.value += response.replies.length;
        loadingState
          ..value.data!.addAll(response.replies)
          ..notifyMutation();
        if (toast && response.hasTitle()) {
          SmartDialog.showToast(response.title);
        }
      } else {
        res.toast();
      }
    } catch (e) {
      if (disposed || !attempt.current) return;
      if (kDebugMode) rethrow;
      SmartDialog.showToast(e.toString());
    }
  });

  @override
  Future<void> onRefresh() {
    foldCard = null;
    return super.onRefresh();
  }
}

mixin ReplyFoldMixin on BaseReplyFoldMixin<MainListReply> {
  @override
  List<ReplyInfo>? getDataList(MainListReply response) {
    getFoldCard(response.mixedCards);
    return response.replies;
  }
}
