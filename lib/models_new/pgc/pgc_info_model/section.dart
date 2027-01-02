import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart';

class Section {
  String? title;
  List<EpisodeItem>? episodes;

  Section.fromJson(Map<String, dynamic> json)
    : title = json['title'] as String?,
      episodes = json.objects('episodes', EpisodeItem.fromJson);
}
