import 'package:pilinarafuture/models_new/space/space/item.dart';

class SpaceSeries {
  List<Item>? item;

  SpaceSeries.fromJson(Map<String, dynamic> json)
    : item = (json['item'] as List<dynamic>?)
          ?.map((e) => Item.fromJson(e as Map<String, dynamic>))
          .toList();
}
