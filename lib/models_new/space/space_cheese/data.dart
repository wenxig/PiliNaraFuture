import 'package:pilinarafuture/models_new/space/space_cheese/item.dart';
import 'package:pilinarafuture/models_new/space/space_cheese/page.dart';

class SpaceCheeseData {
  List<SpaceCheeseItem>? items;
  SpaceCheesePage? page;

  SpaceCheeseData.fromJson(Map<String, dynamic> json)
    : items = (json['items'] as List<dynamic>?)
          ?.map((e) => SpaceCheeseItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      page = json['page'] == null
          ? null
          : SpaceCheesePage.fromJson(json['page'] as Map<String, dynamic>);
}
