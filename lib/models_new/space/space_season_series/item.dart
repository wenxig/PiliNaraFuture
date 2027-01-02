import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space_season_series/page.dart';
import 'package:pilinarafuture/models_new/space/space_season_series/season.dart';

class SpaceSsData {
  SpaceSsPage? page;
  List<SpaceSsModel>? seasonsList;
  List<SpaceSsModel>? seriesList;

  SpaceSsData.fromJson(Map<String, dynamic> json)
    : page = json.object('page', SpaceSsPage.fromJson),
      seasonsList = json.objects('seasons_list', SpaceSsModel.fromJson),
      seriesList = json.objects('series_list', SpaceSsModel.fromJson);
}
