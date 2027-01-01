import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models/model_video.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

abstract class BaseRcmdVideoItemModel extends BaseVideoItemModel {
  String? goto;
  String? uri;
  String? rcmdReason;

  // app推荐专属
  int? param;
  String? pgcBadge;
}

class RcmdVideoItemModel extends BaseRcmdVideoItemModel {
  RcmdVideoItemModel.fromJson(Map<String, dynamic> json) {
    aid = safeToInt(json["id"]);
    bvid = json["bvid"] as String?;
    cid = safeToInt(json["cid"]);
    goto = json["goto"] as String?;
    uri = json["uri"] as String?;
    cover = json["pic"] as String?;
    title = json["title"] as String;
    duration = safeToInt(json["duration"]) ?? 0;
    pubdate = safeToInt(json["pubdate"]);
    owner = Owner.fromJson(json["owner"] as Map<String, dynamic>);
    stat = Stat.fromJson(json["stat"] as Map<String, dynamic>);
    isFollowed = json["is_followed"] == 1;
    // rcmdReason = json["rcmd_reason"] != null
    //     ? RcmdReason.fromJson(json["rcmd_reason"])
    //     : RcmdReason(content: '');
    rcmdReason = json["rcmd_reason"]?['content'] as String?;
  }

  // @override
  // String? get desc => null;
}

// @HiveType(typeId: 2)
// class RcmdReason {
//   RcmdReason({
//     this.reasonType,
//     this.content,
//   });
// //   int? reasonType;
// //   String? content;
//
//   RcmdReason.fromJson(Map<String, dynamic> json) {
//     reasonType = json["reason_type"];
//     content = json["content"] ?? '';
//   }
// }
