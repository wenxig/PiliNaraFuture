import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space/order.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';

class Archive {
  List<Order>? order;
  int? count;
  List<SpaceArchiveItem>? item;

  Archive.fromJson(Map<String, dynamic> json)
    : order = json.objects('order', Order.fromJson),
      count = json['count'] as int?,
      item = json.objects('item', SpaceArchiveItem.fromJson);
}
