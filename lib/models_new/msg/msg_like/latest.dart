import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/item.dart';

class Latest {
  List<MsgLikeItem>? items;
  int? lastViewAt;

  Latest.fromJson(Map<String, dynamic> json)
    : items = json.objects('items', MsgLikeItem.fromJson),
      lastViewAt = json['last_view_at'] as int?;
}
