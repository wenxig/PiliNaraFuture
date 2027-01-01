import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_data_item.dart';

class CardData {
  final CardDataItem? myIdolV1;
  final CardDataItem? areaEntranceV3;

  const CardData({
    this.myIdolV1,
    this.areaEntranceV3,
  });

  factory CardData.fromJson(Map<String, dynamic> json) => CardData(
    myIdolV1: json.object('my_idol_v1', CardDataItem.fromJson),
    areaEntranceV3: json.object('area_entrance_v3', CardDataItem.fromJson),
  );

  static const kAreaEntrance = CardData(
    areaEntranceV3: CardDataItem.kAreaEntrance,
  );
}
