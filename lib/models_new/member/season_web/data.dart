import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/member/season_web/archive.dart';
import 'package:pilinarafuture/models_new/member/season_web/page.dart';

class SeasonWebData {
  List<SeasonArchive>? archives;
  Page? page;

  SeasonWebData.fromJson(Map<String, dynamic> json)
    : archives = json.objects('archives', SeasonArchive.fromJson),
      page = json.object('page', Page.fromJson);
}
