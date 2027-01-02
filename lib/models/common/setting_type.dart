import 'package:pilinarafuture/i18n/strings.dart';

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
}
