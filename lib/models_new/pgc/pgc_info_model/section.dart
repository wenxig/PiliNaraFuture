import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart';

class Section {
  String? title;
  List<EpisodeItem>? episodes;

  Section.fromJson(Map<String, dynamic> json)
    : title = json['title'],
      episodes = (json['episodes'] as List<dynamic>?)
          ?.map((e) => EpisodeItem.fromJson(e as Map<String, dynamic>))
          .toList();
}
