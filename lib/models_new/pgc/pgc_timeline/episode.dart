class Episode {
  String? cover;
  int? episodeId;
  int? follow;
  String? pubIndex;
  String? pubTime;
  int? seasonId;
  String? title;

  Episode.fromJson(Map<String, dynamic> json)
    : cover = json['cover'] as String?,
      episodeId = json['episode_id'] as int?,
      follow = json['follow'] as int?,
      pubIndex = json['pub_index'] as String?,
      pubTime = json['pub_time'] as String?,
      seasonId = json['season_id'] as int?,
      title = json['title'] as String?;
}
