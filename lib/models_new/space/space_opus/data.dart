import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space_opus/item.dart';

class SpaceOpusData {
  bool? hasMore;
  List<SpaceOpusItemModel>? items;
  String? offset;

  SpaceOpusData.fromJson(Map<String, dynamic> json)
    : hasMore = json['has_more'] as bool?,
      items = json.objects('items', SpaceOpusItemModel.fromJson),
      offset = json['offset'] as String?;
}
