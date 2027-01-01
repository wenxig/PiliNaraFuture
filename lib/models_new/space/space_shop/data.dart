import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space_shop/item.dart';

class SpaceShopData {
  List<SpaceShopItem>? data;
  bool? showMoreTab;
  String? clickUrl;
  String? showMoreDesc;
  bool? haveNextPage;

  SpaceShopData.fromJson(Map<String, dynamic> json)
    : data = json.objects('data', SpaceShopItem.fromJson),
      showMoreTab = json['showMoreTab'] as bool?,
      clickUrl = json['clickUrl'] as String?,
      showMoreDesc = json['showMoreDesc'] as String?,
      haveNextPage = json['haveNextPage'] as bool?;
}
