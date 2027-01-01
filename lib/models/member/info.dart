import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_avatar.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/watched_show.dart';

class MemberInfoModel {
  MemberInfoModel({
    this.mid,
    this.name,
    this.sex,
    this.face,
    this.sign,
    this.level,
    this.isFollowed,
    this.topPhoto,
    this.official,
    this.vip,
    this.liveRoom,
    this.isSeniorMember,
  });

  int? mid;
  String? name;
  String? sex;
  String? face;
  String? sign;
  int? level;
  bool? isFollowed;
  String? topPhoto;
  BaseOfficialVerify? official;
  Vip? vip;
  LiveRoom? liveRoom;
  int? isSeniorMember;

  MemberInfoModel.fromJson(Map<String, dynamic> json) {
    mid = json['mid'] as int?;
    name = json['name'] as String?;
    sex = json['sex'] as String?;
    face = json['face'] as String?;
    sign = json['sign'] as String?;
    level = json['level'] as int?;
    isFollowed = json['is_followed'] as bool?;
    topPhoto = json['top_photo'] as String?;
    official = json.object('official', BaseOfficialVerify.fromJson);
    vip = Vip.fromJson(json['vip'] as Map<String, dynamic>);
    liveRoom = json.object('live_room', LiveRoom.fromJson);
    isSeniorMember = json['is_senior_member'] as int?;
  }
}

class LiveRoom {
  LiveRoom({
    this.roomStatus,
    this.liveStatus,
    this.url,
    this.title,
    this.cover,
    this.roomId,
    this.roundStatus,
    this.watchedShow,
  });

  int? roomStatus;
  int? liveStatus;
  String? url;
  String? title;
  String? cover;
  int? roomId;
  int? roundStatus;
  WatchedShow? watchedShow;

  LiveRoom.fromJson(Map<String, dynamic> json) {
    roomStatus = json['roomStatus'] as int?;
    liveStatus = json['liveStatus'] as int?;
    url = json['url'] as String?;
    title = json['title'] as String?;
    cover = json['cover'] as String?;
    roomId = json['roomid'] as int?;
    roundStatus = json['roundStatus'] as int?;
    watchedShow = json.object('watched_show', WatchedShow.fromJson);
  }
}
