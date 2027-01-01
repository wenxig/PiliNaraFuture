import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/i18n/strings.dart';

class BgmRecommend {
  BgmRecommend({
    required this.bvid,
    required this.cid,
    required this.cover,
    required this.title,
    required this.upNickName,
    required this.play,
    required this.danmu,
    required this.duration,
    required this.labelList,
  });

  final String? bvid;
  final int? cid;
  final String? cover;
  final String? title;
  final String? upNickName;
  final int? play;
  final int? danmu;
  final int? duration;
  final List<LabelList>? labelList;

  factory BgmRecommend.fromJson(Map<String, dynamic> json) {
    return BgmRecommend(
      bvid: json["bvid"] as String?,
      cid: json["cid"] as int?,
      cover: json["cover"] as String?,
      title: json["title"] as String?,
      upNickName: json["up_nick_name"] as String?,
      play: json["play"] as int?,
      danmu: json["danmu"] as int?,
      duration: json["duration"] as int?,
      labelList: json.objects('label_list', LabelList.fromJson),
    );
  }
}

class LabelList {
  LabelList({required this.name});

  final String? name;

  factory LabelList.fromJson(Map<String, dynamic> json) {
    return LabelList(name: json["name"] as String?);
  }
}

enum MusicRecommendOrderType {
  defaultOrder('music.order.defaultOrder'),
  play('music.order.play'),
  danmu('music.order.danmu'),
  duration('music.order.duration');

  final String _localeKey;
  String get label => tr(_localeKey);

  const MusicRecommendOrderType(this._localeKey);
}
