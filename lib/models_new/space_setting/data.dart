import 'package:pilinarafuture/models_new/space_setting/privacy.dart';

class SpaceSettingData {
  Privacy? privacy;

  SpaceSettingData.fromJson(Map<String, dynamic> json)
    : privacy = json['privacy'] == null
          ? null
          : Privacy.fromJson(json['privacy'] as Map<String, dynamic>);
}
