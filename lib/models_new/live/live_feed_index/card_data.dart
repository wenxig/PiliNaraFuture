import 'package:pilinarafuture/models_new/live/live_feed_index/card_data_item.dart';

class CardData {
  final CardDataItem? myIdolV1;
  final CardDataItem? areaEntranceV3;

  const CardData({
    this.myIdolV1,
    this.areaEntranceV3,
  });

  factory CardData.fromJson(Map<String, dynamic> json) => CardData(
    myIdolV1: json['my_idol_v1'] == null
        ? null
        : CardDataItem.fromJson(json['my_idol_v1'] as Map<String, dynamic>),
    areaEntranceV3: json['area_entrance_v3'] == null
        ? null
        : CardDataItem.fromJson(
            json['area_entrance_v3'] as Map<String, dynamic>,
          ),
  );

  static const kAreaEntrance = CardData(
    areaEntranceV3: CardDataItem.kAreaEntrance,
  );
}
