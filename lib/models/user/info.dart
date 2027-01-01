import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/utils/extension/map_ext.dart';

part 'info.g.dart';

@HiveType(typeId: 4)
class UserInfoData {
  UserInfoData({
    this.isLogin,
    this.emailVerified,
    this.face,
    this.levelInfo,
    this.mid,
    this.mobileVerified,
    this.money,
    this.moral,
    this.official,
    this.officialVerify,
    this.pendant,
    this.scores,
    this.uname,
    this.vipDueDate,
    this.vipStatus,
    this.vipType,
    this.vipPayType,
    this.vipThemeType,
    this.vipLabel,
    this.vipAvatarSub,
    this.vipNicknameColor,
    this.wallet,
    this.hasShop,
    this.shopUrl,
    this.isSeniorMember,
  });
  UserInfoData withIdentity({String? name, String? avatar, num? money}) =>
      UserInfoData(
        isLogin: isLogin,
        emailVerified: emailVerified,
        face: avatar ?? face,
        levelInfo: levelInfo,
        mid: mid,
        mobileVerified: mobileVerified,
        money: money?.toDouble() ?? this.money,
        moral: moral,
        official: official,
        officialVerify: officialVerify,
        pendant: pendant,
        scores: scores,
        uname: name ?? uname,
        vipDueDate: vipDueDate,
        vipStatus: vipStatus,
        vipType: vipType,
        vipPayType: vipPayType,
        vipThemeType: vipThemeType,
        vipLabel: vipLabel,
        vipAvatarSub: vipAvatarSub,
        vipNicknameColor: vipNicknameColor,
        wallet: wallet,
        hasShop: hasShop,
        shopUrl: shopUrl,
        isSeniorMember: isSeniorMember,
      );

  @HiveField(0)
  bool? isLogin;
  @HiveField(1)
  int? emailVerified;
  @HiveField(2)
  String? face;
  @HiveField(3)
  LevelInfo? levelInfo;
  @HiveField(4)
  int? mid;
  @HiveField(5)
  int? mobileVerified;
  @HiveField(6)
  double? money;
  @HiveField(7)
  int? moral;
  @HiveField(8)
  Map<Object?, Object?>? official;
  @HiveField(9)
  Map<Object?, Object?>? officialVerify;
  @HiveField(10)
  Map<Object?, Object?>? pendant;

  String? get pendantImage => Pendant.imageFrom(pendant);
  @HiveField(11)
  int? scores;
  @HiveField(12)
  String? uname;
  @HiveField(13)
  int? vipDueDate;
  @HiveField(14)
  int? vipStatus;
  @HiveField(15)
  int? vipType;
  @HiveField(16)
  int? vipPayType;
  @HiveField(17)
  int? vipThemeType;
  @HiveField(18)
  Map<Object?, Object?>? vipLabel;
  @HiveField(19)
  int? vipAvatarSub;
  @HiveField(20)
  String? vipNicknameColor;
  @HiveField(21)
  Map<Object?, Object?>? wallet;
  @HiveField(22)
  bool? hasShop;
  @HiveField(23)
  String? shopUrl;
  @HiveField(24)
  int? isSeniorMember;

  UserInfoData.fromJson(Map<String, dynamic> json) {
    isLogin = json['isLogin'] as bool? ?? false;
    emailVerified = json['email_verified'] as int?;
    face = json['face'] as String?;
    levelInfo = json.object('level_info', LevelInfo.fromJson);
    mid = json['mid'] as int?;
    mobileVerified = json['mobile_verified'] as int?;
    money = (json['money'] as num?)?.toDouble();
    moral = json['moral'] as int?;
    official = json['official'] as Map<Object?, Object?>?;
    officialVerify = json['officialVerify'] as Map<Object?, Object?>?;
    pendant = json['pendant'] as Map<Object?, Object?>?;
    scores = json['scores'] as int?;
    uname = json['uname'] as String?;
    vipDueDate = json['vipDueDate'] as int?;
    vipStatus = json['vipStatus'] as int?;
    vipType = json['vipType'] as int?;
    vipPayType = json['vip_pay_type'] as int?;
    vipThemeType = json['vip_theme_type'] as int?;
    vipLabel = json['vip_label'] as Map<Object?, Object?>?;
    vipAvatarSub = json['vip_avatar_subscript'] as int?;
    vipNicknameColor = json['vip_nickname_color'] as String?;
    wallet = json['wallet'] as Map<Object?, Object?>?;
    hasShop = json['has_shop'] as bool?;
    shopUrl = json['shop_url'] as String?;
    isSeniorMember = json['is_senior_member'] as int?;
  }

  @override
  int get hashCode => Object.hash(mid, uname, face, money, vipStatus);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is UserInfoData &&
            isLogin == other.isLogin &&
            face == other.face &&
            pendantImage == other.pendantImage &&
            levelInfo == other.levelInfo &&
            mid == other.mid &&
            money == other.money &&
            uname == other.uname &&
            vipDueDate == other.vipDueDate &&
            vipStatus == other.vipStatus &&
            isSeniorMember == other.isSeniorMember;
  }
}

@HiveType(typeId: 5)
class LevelInfo {
  LevelInfo({
    this.currentLevel,
    this.currentMin,
    this.currentExp,
    this.nextExp,
  });
  @HiveField(0)
  int? currentLevel;
  @HiveField(1)
  int? currentMin;
  @HiveField(2)
  int? currentExp;
  @HiveField(3)
  int? nextExp;

  LevelInfo.fromJson(Map<String, dynamic> json) {
    currentLevel = json['current_level'] as int?;
    currentMin = json['current_min'] as int?;
    currentExp = json['current_exp'] as int?;
    nextExp = currentLevel == 6 ? currentExp : json['next_exp'] as int?;
  }

  @override
  int get hashCode => currentExp.hashCode;

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        other is LevelInfo && currentExp == other.currentExp;
  }
}
