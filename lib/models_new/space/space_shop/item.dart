import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space_shop/below_label.dart';
import 'package:pilinarafuture/models_new/space/space_shop/benefit_info.dart';
import 'package:pilinarafuture/models_new/space/space_shop/cover.dart';
import 'package:pilinarafuture/models_new/space/space_shop/net_price.dart';

class SpaceShopItem {
  Cover? cover;
  String? title;
  String? cardUrl;
  List<BelowLabel>? belowLabels;
  NetPrice? netPrice;
  List<BenefitInfo>? benefitInfos;
  String? itemSourceName;

  SpaceShopItem.fromJson(Map<String, dynamic> json)
    : cover = json.object('cover', Cover.fromJson),
      title = json['title'] as String?,
      cardUrl = json['cardUrl'] as String?,
      belowLabels = json.objects('belowLabels', BelowLabel.fromJson),
      netPrice = json.object('netPrice', NetPrice.fromJson),
      benefitInfos = json.objects('benefitInfos', BenefitInfo.fromJson),
      itemSourceName = json['itemSourceName'] as String?;
}
