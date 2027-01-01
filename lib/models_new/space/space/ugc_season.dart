import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space/item.dart';

class UgcSeason {
  int? count;
  List<Item>? item;

  UgcSeason({this.count, this.item});

  factory UgcSeason.fromJson(Map<String, dynamic> json) => UgcSeason(
    count: json['count'] as int?,
    item: json.objects('item', Item.fromJson),
  );
}
