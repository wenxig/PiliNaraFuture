import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space_cheese/item.dart';
import 'package:pilinarafuture/models_new/space/space_cheese/page.dart';

class SpaceCheeseData {
  List<SpaceCheeseItem>? items;
  SpaceCheesePage? page;

  SpaceCheeseData.fromJson(Map<String, dynamic> json)
    : items = json.objects('items', SpaceCheeseItem.fromJson),
      page = json.object('page', SpaceCheesePage.fromJson);
}
