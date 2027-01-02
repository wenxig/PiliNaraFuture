import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space/item.dart';

class SpaceSeries {
  List<Item>? item;

  SpaceSeries.fromJson(Map<String, dynamic> json)
    : item = json.objects('item', Item.fromJson);
}
