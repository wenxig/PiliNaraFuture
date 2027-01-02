import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space/space_season_series/meta.dart';

class SpaceSsModel {
  SpaceSsMeta? meta;

  SpaceSsModel.fromJson(Map<String, dynamic> json)
    : meta = json.object('meta', SpaceSsMeta.fromJson);
}
