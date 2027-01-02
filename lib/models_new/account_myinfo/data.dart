import 'package:pilinarafuture/models/common/member/profile_type.dart';

final class AccountMyInfoData {
  final int? mid;
  final String? name;
  final String? sign;
  final num? coins;
  final String? birthday;
  final String? face;
  final int? sex;

  const AccountMyInfoData({
    this.mid,
    this.name,
    this.sign,
    this.coins,
    this.birthday,
    this.face,
    this.sex,
  });

  AccountMyInfoData.fromJson(Map<String, dynamic> json)
    : mid = json['mid'] as int?,
      name = json['name'] as String?,
      sign = json['sign'] as String?,
      coins = json['coins'] as num?,
      birthday = json['birthday'] as String?,
      face = json['face'] as String?,
      sex = json['sex'] as int?;

  static const renameCost = 6;
  bool get canRename => (coins ?? 0) >= renameCost;
  AccountMyInfoData edited(ProfileType field, String value) =>
      AccountMyInfoData(
        mid: mid,
        face: face,
        name: field == .uname ? value : name,
        sign: field == .sign ? value : sign,
        birthday: field == .birthday ? value : birthday,
        sex: field == .sex ? int.parse(value) : sex,
        coins: field == .uname && coins != null ? coins! - renameCost : coins,
      );
}
