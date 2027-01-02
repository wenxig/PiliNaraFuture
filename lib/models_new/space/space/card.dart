import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/models_new/space/space/achieve.dart';
import 'package:pilinarafuture/models_new/space/space/followings_followed_upper.dart';
import 'package:pilinarafuture/models_new/space/space/level_info.dart';
import 'package:pilinarafuture/models_new/space/space/likes.dart';
import 'package:pilinarafuture/models_new/space/space/live_fans_wearing.dart';
import 'package:pilinarafuture/models_new/space/space/official_verify.dart';
import 'package:pilinarafuture/models_new/space/space/pr_info.dart';
import 'package:pilinarafuture/models_new/space/space/relation.dart';
import 'package:pilinarafuture/models_new/space/space/space_tag.dart';

class SpaceCard {
  String? mid;
  String? name;
  String? face;
  int? regtime;
  String? birthday;
  int? article;
  int? fans;
  int? friend;
  int? attention;
  String? sign;
  LevelInfo? levelInfo;
  Pendant? pendant;
  OfficialVerify? officialVerify;
  Vip? vip;
  int? silence;
  int? endTime;
  String? silenceUrl;
  Likes? likes;
  Achieve? achieve;
  SpaceRelation? relation;
  LiveFansWearing? liveFansWearing;
  List<SpaceTag>? spaceTag;
  SpacePrInfo? prInfo;
  FollowingsFollowedUpper? followingsFollowedUpper;
  String? medalName;

  SpaceCard.fromJson(Map<String, dynamic> json)
    : mid = json['mid'] as String?,
      name = json['name'] as String?,
      face = json['face'] as String?,
      regtime = json['regtime'] as int?,
      birthday = json['birthday'] as String?,
      article = json['article'] as int?,
      fans = json['fans'] as int?,
      friend = json['friend'] as int?,
      attention = json['attention'] as int?,
      sign = json['sign'] as String?,
      levelInfo = json.object('level_info', LevelInfo.fromJson),
      pendant = json.object('pendant', Pendant.fromJson),
      officialVerify = json.object('official_verify', OfficialVerify.fromJson),
      vip = json.object('vip', Vip.fromJson),
      silence = json['silence'] as int?,
      endTime = json['end_time'] as int?,
      silenceUrl = json['silence_url'] as String?,
      likes = json.object('likes', Likes.fromJson),
      achieve = json.object('achieve', Achieve.fromJson),
      relation = json.object('relation', SpaceRelation.fromJson),
      liveFansWearing = json.object(
        'live_fans_wearing',
        LiveFansWearing.fromJson,
      ),
      spaceTag = (json['space_tag'] as List<dynamic>?)
          ?.where((e) => const ['location', 'real_name'].contains(e['type']))
          .map((e) => SpaceTag.fromJson(e as Map<String, dynamic>))
          .toList(),
      prInfo = json.object('pr_info', SpacePrInfo.fromJson),
      followingsFollowedUpper = json.object(
        'followings_followed_upper',
        FollowingsFollowedUpper.fromJson,
      );
}
