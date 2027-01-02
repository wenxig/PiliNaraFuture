import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/common/episode_panel_type.dart';
import 'package:pilinarafuture/models/common/pgc_episode_type.dart';
import 'package:pilinarafuture/models_new/video/video_detail/arc.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode_base.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';

export 'package:pilinarafuture/models_new/video/video_detail/episode_base.dart';

typedef ShowEpisodes = void Function({
  required EpisodeType? type,
  PgcEpisodeType? episodeType,
});

class EpisodeItem extends BaseEpisodeItem {
  int? seasonId;
  int? sectionId;
  int? attribute;
  Arc? arc;
  Part? page;
  List<Part>? pages;
  @override
  String? get cover => arc?.pic;

  EpisodeItem({
    this.seasonId,
    this.sectionId,
    super.id,
    super.aid,
    super.cid,
    super.title,
    this.attribute,
    this.arc,
    this.page,
    super.bvid,
    this.pages,
    super.badge,
  });

  factory EpisodeItem.fromJson(Map<String, dynamic> json) => EpisodeItem(
    seasonId: json['season_id'] as int?,
    sectionId: json['section_id'] as int?,
    id: json['id'] as int?,
    aid: json['aid'] as int?,
    cid: json['cid'] as int?,
    title: json['title'] as String?,
    attribute: json['attribute'] as int?,
    arc: json.object('arc', Arc.fromJson),
    page: json.object('page', Part.fromJson),
    bvid: json['bvid'] as String?,
    pages: json.objects('pages', Part.fromJson),
    badge: json['badge'] as String?,
  );
}
