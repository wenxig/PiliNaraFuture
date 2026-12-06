import 'package:pilinarafuture/models/model_owner.dart';

class FollowingsFollowedUpper {
  List<Owner>? items;
  String? jumpUrl;

  FollowingsFollowedUpper.fromJson(Map<String, dynamic> json)
    : items = (json['items'] as List?)?.map((e) => Owner.fromJson(e)).toList(),
      jumpUrl = json['jump_url'] as String?;
}
