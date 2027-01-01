import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/space_setting/privacy.dart';

class SpaceSettingData {
  Privacy? privacy;

  SpaceSettingData.fromJson(Map<String, dynamic> json)
    : privacy = json.object('privacy', Privacy.fromJson);
}
