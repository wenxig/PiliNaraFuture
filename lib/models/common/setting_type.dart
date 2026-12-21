import 'package:pilinarafuture/i18n/strings.dart';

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

enum SettingType {
  privacySetting('models.settingType.privacySetting'),
  recommendSetting('models.settingType.recommendSetting'),
  dynamicsSetting('models.settingType.dynamicsSetting'),
  videoSetting('models.settingType.videoSetting'),
  playSetting('models.settingType.playSetting'),
  dmSetting('models.settingType.dmSetting'),
  replySetting('models.settingType.replySetting'),
  styleSetting('models.settingType.styleSetting'),
  roamingSetting('models.settingType.roamingSetting'),
  extraSetting('models.settingType.extraSetting'),
  webdavSetting('models.settingType.webdavSetting'),
  about('models.settingType.about');

  String get title => tr(_titleKey);
  final String _titleKey;
  const SettingType(this._titleKey);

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
    .webdavSetting || .about => throw UnimplementedError(),
  };
}
