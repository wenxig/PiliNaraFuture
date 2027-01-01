import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/horizontal_video_model.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models/model_video.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';

// 稍后再看, 排行榜等网页返回也使用该类
class HotVideoItemModel extends HorizontalVideoModel {
  int? videos;
  int? tid;
  String? tname;
  int? copyright;
  int? ctime;
  int? state;
  String? firstFrame;
  String? pubLocation;

  HotVideoItemModel.fromJson(Map<String, dynamic> json) {
    aid = json["aid"] as int?;
    cid = json["cid"] as int?;
    bvid = json["bvid"] as String?;
    videos = json["videos"] as int?;
    tid = json["tid"] as int?;
    tname = json["tname"] as String?;
    copyright = json["copyright"] as int?;
    cover = json["pic"] as String?;
    title = json["title"] as String;
    pubdate = json["pubdate"] as int?;
    ctime = json["ctime"] as int?;
    desc = json["desc"] as String?;
    state = json["state"] as int?;
    duration = json["duration"] as int;
    owner = Owner.fromJson(json["owner"] as Map<String, dynamic>);
    stat = HotStat.fromJson(json['stat'] as Map<String, dynamic>);
    dimension = json.object('dimension', Dimension.fromJson);
    firstFrame = json["first_frame"] as String?;
    pubLocation = json["pub_location"] as String?;
    redirectUrl = json['redirect_url'] as String?;
    progress = json['progress'] as num?;
    if (json['charging_pay']?['level'] != null) {
      badge = '充电专属';
    } else if (json['rights']?['is_cooperation'] == 1) {
      badge = '合作';
    } else {
      badge = json['pgc_label'] as String?;
    }
  }
}

class HotStat extends Stat {
  int? reply;
  int? favorite;
  num? coin;
  int? share;
  int? nowRank;
  int? hisRank;
  int? dislike;
  int? vt;
  int? vv;

  HotStat.fromJson(Map<String, dynamic> json) : super.fromJson(json) {
    reply = json["reply"] as int?;
    favorite = json["favorite"] as int?;
    coin = json['coin'] as num?;
    share = json["share"] as int?;
    nowRank = json["now_rank"] as int?;
    hisRank = json['his_rank'] as int?;
    dislike = json["dislike"] as int?;
    vt = json['vt'] as int?;
    vv = json["vv"] as int?;
  }
}

// class RcmdReason {
//   RcmdReason({
//     this.rcornerMark,
//     this.content,
//   });

//   int? rcornerMark;
//   String? content = '';

//   RcmdReason.fromJson(Map<String, dynamic> json) {
//     rcornerMark = json["corner_mark"];
//     content = json["content"] ?? '';
//   }
// }
