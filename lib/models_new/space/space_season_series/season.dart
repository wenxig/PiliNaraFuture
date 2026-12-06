import 'package:pilinarafuture/models_new/space/space_season_series/meta.dart';

class SpaceSsModel {
  SpaceSsMeta? meta;

  SpaceSsModel.fromJson(Map<String, dynamic> json)
    : meta = json["meta"] == null ? null : SpaceSsMeta.fromJson(json["meta"]);
}
