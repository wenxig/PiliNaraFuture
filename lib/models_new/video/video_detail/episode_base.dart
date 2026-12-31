import 'package:pilinarafuture/models/common/badge_type.dart';

class BaseEpisodeItem {
  int? id;
  int? aid;
  int? cid;
  int? epId;
  String? bvid;
  String? badge;
  String? title;
  String? cover;

  PBadgeType get badgeType => switch (badge) {
    '预告' => .gray,
    '限免' => .free,
    _ => .primary,
  };

  BaseEpisodeItem({
    this.id,
    this.aid,
    this.cid,
    this.epId,
    this.bvid,
    this.badge,
    this.title,
    this.cover,
  });
}
