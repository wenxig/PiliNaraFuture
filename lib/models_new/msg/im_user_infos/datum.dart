import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_avatar.dart';

class ImUserInfosData {
  int? mid;
  String? name;
  String? face;
  String? sign;
  Vip? vip;
  Pendant? pendant;
  BaseOfficialVerify? official;

  ImUserInfosData.fromJson(Map<String, dynamic> json)
    : mid = json['mid'] as int?,
      name = json['name'] as String?,
      face = json['face'] as String?,
      sign = json['sign'] as String?,
      vip = json.object('vip', Vip.fromJson),
      pendant = json.object('pendant', Pendant.fromJson),
      official = json.object('official', BaseOfficialVerify.fromJson);
}
