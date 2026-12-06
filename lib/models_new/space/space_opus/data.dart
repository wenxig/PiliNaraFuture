import 'package:pilinarafuture/models_new/space/space_opus/item.dart';

class SpaceOpusData {
  bool? hasMore;
  List<SpaceOpusItemModel>? items;
  String? offset;

  SpaceOpusData.fromJson(Map<String, dynamic> json)
    : hasMore = json['has_more'] as bool?,
      items = (json['items'] as List<dynamic>?)
          ?.map((e) => SpaceOpusItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      offset = json['offset'] as String?;
}
