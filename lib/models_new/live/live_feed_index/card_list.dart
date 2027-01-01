import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_data.dart';

class LiveCardList {
  final String? cardType;
  final CardData? cardData;

  const LiveCardList({this.cardType, this.cardData});

  factory LiveCardList.fromJson(Map<String, dynamic> json) => LiveCardList(
    cardType: json['card_type'] as String?,
    cardData: json.object('card_data', CardData.fromJson),
  );

  static const kAreaEntrance = LiveCardList(cardData: CardData.kAreaEntrance);
}
