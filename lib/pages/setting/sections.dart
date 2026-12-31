import 'package:pilinarafuture/models/common/setting_type.dart';
import 'package:pilinarafuture/pages/setting/models/dm_settings.dart';
import 'package:pilinarafuture/pages/setting/models/dynamics_settings.dart';
import 'package:pilinarafuture/pages/setting/models/extra_settings.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/models/play_settings.dart';
import 'package:pilinarafuture/pages/setting/models/privacy_settings.dart';
import 'package:pilinarafuture/pages/setting/models/recommend_settings.dart';
import 'package:pilinarafuture/pages/setting/models/reply_settings.dart';
import 'package:pilinarafuture/pages/setting/models/style_settings.dart';
import 'package:pilinarafuture/pages/setting/models/video_settings.dart';
import 'package:pilinarafuture/pages/setting/models/roaming_settings.dart';

extension SettingSections on SettingType {
  List<SettingsModel> get settings => switch (this) {
    .privacySetting => privacySettings,
    .recommendSetting => recommendSettings,
    .dynamicsSetting => dynamicsSettings,
    .videoSetting => videoSettings,
    .playSetting => playSettings,
    .dmSetting => dmSettings,
    .replySetting => replySettings,
    .styleSetting => styleSettings,
    .roamingSetting => roamingSettings,
    .extraSetting => extraSettings,
    .webdavSetting || .about => const [],
  };
}
