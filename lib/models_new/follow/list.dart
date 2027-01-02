import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/dynamics/up_item.dart';
import 'package:pilinarafuture/models/model_avatar.dart';

class FollowItemModel extends UpItem {
  int? attribute;
  String? sign;
  BaseOfficialVerify? officialVerify;

  FollowItemModel({
    required super.mid,
    this.attribute,
    super.uname,
    super.face,
    super.pendantImage,
    this.sign,
    this.officialVerify,
  });

  factory FollowItemModel.fromJson(
    Map<String, dynamic> json,
  ) => FollowItemModel(
    mid: json['mid'] as int? ?? 0,
    attribute: json['attribute'] as int?,
    uname: json['uname'] as String?,
    face: json['face'] as String?,
    pendantImage: Pendant.imageFrom(json['pendant'] as Map<Object?, Object?>?),
    sign: json['sign'] as String?,
    officialVerify: json.object('official_verify', BaseOfficialVerify.fromJson),
  );
}
