import 'package:pilinarafuture/utils/parse_int.dart';

class SpaceArchiveSeason {
  int? mtime;

  SpaceArchiveSeason.fromJson(Map<String, dynamic> json)
    : mtime = safeToInt(json['mtime']);
}
