import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/models_new/reply/level_info.dart';
import 'package:pilinarafuture/models_new/reply/nameplate.dart';
import 'package:pilinarafuture/models_new/reply/senior.dart';

class ReplyMember {
  String? mid;
  String? uname;
  String? sex;
  String? sign;
  String? avatar;
  String? rank;
  int? faceNftNew;
  int? isSeniorMember;
  Senior? senior;
  LevelInfo? levelInfo;
  Pendant? pendant;
  Nameplate? nameplate;
  BaseOfficialVerify? officialVerify;
  Vip? vip;
  dynamic fansDetail;
  bool? isContractor;
  String? contractDesc;
  dynamic nftInteraction;

  ReplyMember.fromJson(Map<String, dynamic> json)
    : mid = json['mid'] as String?,
      uname = json['uname'] as String?,
      sex = json['sex'] as String?,
      sign = json['sign'] as String?,
      avatar = json['avatar'] as String?,
      rank = json['rank'] as String?,
      faceNftNew = json['face_nft_new'] as int?,
      isSeniorMember = json['is_senior_member'] as int?,
      senior = json.object('senior', Senior.fromJson),
      levelInfo = json.object('level_info', LevelInfo.fromJson),
      pendant = json.object('pendant', Pendant.fromJson),
      nameplate = json.object('nameplate', Nameplate.fromJson),
      officialVerify = json.object(
        'official_verify',
        BaseOfficialVerify.fromJson,
      ),
      vip = json.object('vip', Vip.fromJson),
      fansDetail = json['fans_detail'] as dynamic,
      isContractor = json['is_contractor'] as bool?,
      contractDesc = json['contract_desc'] as String?,
      nftInteraction = json['nft_interaction'] as dynamic;
}
