import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';

class SectionItem {
  int? seasonId;
  int? id;
  String? title;
  int? type;
  List<EpisodeItem>? episodes;

  SectionItem.fromJson(Map<String, dynamic> json)
    : seasonId = json['season_id'] as int?,
      id = json['id'] as int?,
      title = json['title'] as String?,
      type = json['type'] as int?,
      episodes = json.objects('episodes', EpisodeItem.fromJson);
}
