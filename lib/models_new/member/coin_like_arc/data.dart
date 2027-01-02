import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/member/coin_like_arc/item.dart';

class CoinLikeArcData {
  int? count;
  List<CoinLikeArcItem>? item;

  CoinLikeArcData.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      item = json.objects('item', CoinLikeArcItem.fromJson);
}
