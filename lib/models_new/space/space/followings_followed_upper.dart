import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_owner.dart';

class FollowingsFollowedUpper {
  List<Owner>? items;
  String? jumpUrl;

  FollowingsFollowedUpper.fromJson(Map<String, dynamic> json)
    : items = json.objects('items', Owner.fromJson),
      jumpUrl = json['jump_url'] as String?;
}
