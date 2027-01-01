import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_avatar.dart';

class Author {
  int? mid;
  String? name;
  String? face;
  int? level;
  int? isSeniorMember;
  Vip? vipInfo;
  Pendant? pendant;
  BaseOfficialVerify? official;

  Author({
    this.mid,
    this.name,
    this.face,
    this.level,
    this.isSeniorMember,
    this.vipInfo,
    this.pendant,
    this.official,
  });

  factory Author.fromJson(Map<String, dynamic> json) => Author(
    mid: json['mid'] as int?,
    name: json['name'] as String?,
    face: json['face'] as String?,
    level: json['level'] as int?,
    isSeniorMember: json['is_senior_member'] as int?,
    vipInfo: json.object('vip_info', Vip.fromJson),
    pendant: json.object('pendant', Pendant.fromJson),
    official: json.object('official', BaseOfficialVerify.fromJson),
  );
}
