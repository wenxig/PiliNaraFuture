import 'package:pilinarafuture/models_new/space/space_season_series/page.dart';
import 'package:pilinarafuture/models_new/space/space_season_series/season.dart';

class SpaceSsData {
  SpaceSsPage? page;
  List<SpaceSsModel>? seasonsList;
  List<SpaceSsModel>? seriesList;

  SpaceSsData.fromJson(Map<String, dynamic> json)
    : page = json["page"] == null ? null : SpaceSsPage.fromJson(json["page"]),
      seasonsList = (json["seasons_list"] as List?)
          ?.map((e) => SpaceSsModel.fromJson(e))
          .toList(),
      seriesList = (json["series_list"] as List?)
          ?.map((e) => SpaceSsModel.fromJson(e))
          .toList();
}
