import 'package:pilinarafuture/models_new/member/coin_like_arc/item.dart';

class CoinLikeArcData {
  int? count;
  List<CoinLikeArcItem>? item;

  CoinLikeArcData.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      item = (json['item'] as List<dynamic>?)
          ?.map((e) => CoinLikeArcItem.fromJson(e as Map<String, dynamic>))
          .toList();
}
