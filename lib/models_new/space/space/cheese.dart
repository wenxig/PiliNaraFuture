import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space/item.dart';

class Cheese {
  int? count;
  List<Item>? item;

  Cheese.fromJson(Map<String, dynamic> json)
    : count = json['count'] as int?,
      item = json.objects('item', Item.fromJson);
}
