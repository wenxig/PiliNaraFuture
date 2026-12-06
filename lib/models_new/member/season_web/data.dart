import 'package:pilinarafuture/models_new/member/season_web/archive.dart';
import 'package:pilinarafuture/models_new/member/season_web/page.dart';

class SeasonWebData {
  List<SeasonArchive>? archives;
  Page? page;

  SeasonWebData.fromJson(Map<String, dynamic> json)
    : archives = (json['archives'] as List<dynamic>?)
          ?.map((e) => SeasonArchive.fromJson(e as Map<String, dynamic>))
          .toList(),
      page = json['page'] == null
          ? null
          : Page.fromJson(json['page'] as Map<String, dynamic>);
}
