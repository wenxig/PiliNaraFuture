import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models_new/later/bangumi.dart';
import 'package:pilinarafuture/models_new/later/rights.dart';
import 'package:pilinarafuture/models_new/later/stat.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';
import 'package:pilinarafuture/utils/parse_string.dart';

class LaterItemModel {
  int? aid;
  String? pic;
  String? title;
  String? subtitle;
  int? pubdate;
  int? duration;
  String? redirectUrl;
  Rights? rights;
  Owner? owner;
  Stat? stat;
  Bangumi? bangumi;
  int? cid;
  int? progress;
  String? bvid;
  bool? isPgc;
  String? pgcLabel;
  bool? isPugv;
  bool? isCharging;
  Dimension? dimension;

  LaterItemModel({
    this.aid,
    this.pic,
    this.title,
    this.subtitle,
    this.pubdate,
    this.duration,
    this.redirectUrl,
    this.rights,
    this.owner,
    this.stat,
    this.bangumi,
    this.cid,
    this.progress,
    this.bvid,
    this.isPgc,
    this.pgcLabel,
    this.isPugv,
    this.isCharging,
    this.dimension,
  });

  factory LaterItemModel.fromJson(Map<String, dynamic> json) => LaterItemModel(
    aid: json['aid'] as int?,
    pic: json['pic'] as String?,
    title: json['title'] as String?,
    pubdate: json['pubdate'] as int?,
    duration: json['duration'] as int?,
    redirectUrl: json['redirect_url'] as String?,
    rights: json.object('rights', Rights.fromJson),
    owner: json.object('owner', Owner.fromJson),
    stat: json.object('stat', Stat.fromJson),
    bangumi: json.object('bangumi', Bangumi.fromJson),
    subtitle: json['bangumi'] == null
        ? null
        : (json['title'] as String).replaceFirst(
            '${json['bangumi']['season']['title']} ',
            '',
          ),
    cid: json['cid'] as int?,
    progress: json['progress'] as int?,
    bvid: json['bvid'] as String?,
    isPgc: json['is_pgc'] as bool?,
    pgcLabel: nonNullOrEmptyString(json['pgc_label'] as String?),
    isPugv: json['is_pugv'] as bool?,
    isCharging: json['charging_pay']?['level'] != null,
    dimension: json.object('dimension', Dimension.fromJson),
  );
}
