class SpaceArchiveSeason {
  dynamic mtime;

  SpaceArchiveSeason.fromJson(Map<String, dynamic> json)
    : mtime = json['mtime'];
}
