import 'package:pilinarafuture/models_new/video/video_detail/stat_detail.dart';

class PgcStat extends StatDetail {
  PgcStat.fromJson(Map<String, dynamic> json) {
    coin = json["coins"] as num? ?? 0;
    danmaku = json["danmakus"] as int?;
    favorite = json["favorite"] as int? ?? 0;
    like = json["likes"] as int? ?? 0;
    reply = json["reply"] as int?;
    share = json["share"] as int?;
    view = json["views"] as int?;
  }
}
