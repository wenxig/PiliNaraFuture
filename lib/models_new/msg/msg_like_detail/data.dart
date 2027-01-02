import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/msg/msg_like_detail/card.dart';
import 'package:pilinarafuture/models_new/msg/msg_like_detail/item.dart';
import 'package:pilinarafuture/models_new/msg/msg_like_detail/page.dart';

class MsgLikeDetailData {
  MsgLikeDetailPage? page;
  MsgLikeDetailCard? card;
  List<MsgLikeDetailItem>? items;

  MsgLikeDetailData.fromJson(Map<String, dynamic> json)
    : page = json.object('page', MsgLikeDetailPage.fromJson),
      card = json.object('card', MsgLikeDetailCard.fromJson),
      items = json.objects('items', MsgLikeDetailItem.fromJson);
}
