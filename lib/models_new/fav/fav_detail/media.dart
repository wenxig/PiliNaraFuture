import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/cnt_info.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/ogv.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/ugc.dart';

class FavDetailItemModel {
  int? id;
  int? type;
  String? title;
  String? cover;
  String? intro;
  int? duration;
  Owner? upper;
  int? attr;
  CntInfo? cntInfo;
  int? favTime;
  String? bvid;
  Ogv? ogv;
  Ugc? ugc;

  FavDetailItemModel({
    this.id,
    this.type,
    this.title,
    this.cover,
    this.intro,
    this.duration,
    this.upper,
    this.attr,
    this.cntInfo,
    this.favTime,
    this.bvid,
    this.ogv,
    this.ugc,
  });

  factory FavDetailItemModel.fromJson(Map<String, dynamic> json) =>
      FavDetailItemModel(
        id: json['id'] as int?,
        type: json['type'] as int?,
        title: json['title'] as String?,
        cover: json['cover'] as String?,
        intro: json['intro'] as String?,
        duration: json['duration'] as int?,
        upper: json.object('upper', Owner.fromJson),
        attr: json['attr'] as int?,
        cntInfo: json.object('cnt_info', CntInfo.fromJson),
        favTime: json['fav_time'] as int?,
        bvid: (json['bvid'] ?? json['bv_id']) as String?,
        ogv: json.object('ogv', Ogv.fromJson),
        ugc: json.object('ugc', Ugc.fromJson),
      );
}
