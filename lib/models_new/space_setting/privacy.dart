import 'package:pilinarafuture/i18n/strings.dart';

class SpaceSettingModel {
  SpaceSettingModel({
    required this.name,
    required this.key,
    required this.value,
    this.isReverse = false,
  });

  String name;
  String key;
  int? value;
  bool isReverse;

  bool get boolVal => isReverse ? value == 0 : value == 1;
}

class Privacy {
  List<SpaceSettingModel> list1;
  List<SpaceSettingModel> list2;
  List<SpaceSettingModel> list3;

  Privacy.fromJson(Map<String, dynamic> json)
    : list1 = [
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.fav_video'),
          key: 'fav_video',
          value: json['fav_video'],
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.bangumi'),
          key: 'bangumi',
          value: json['bangumi'],
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.comic'),
          key: 'comic',
          value: json['comic'],
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.coins_video'),
          key: 'coins_video',
          value: json['coins_video'],
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.likes_video'),
          key: 'likes_video',
          value: json['likes_video'],
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.played_game'),
          key: 'played_game',
          value: json['played_game'],
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.dress_up'),
          key: 'dress_up',
          value: json['dress_up'],
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.disable_following'),
          key: 'disable_following',
          value: json['disable_following'],
          isReverse: true,
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.disable_show_fans'),
          key: 'disable_show_fans',
          value: json['disable_show_fans'],
          isReverse: true,
        ),
      ],
      list2 = [
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.close_space_medal'),
          key: 'close_space_medal',
          value: json['close_space_medal'],
          isReverse: true,
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.only_show_wearing'),
          key: 'only_show_wearing',
          value: json['only_show_wearing'],
          isReverse: true,
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.disable_show_school'),
          key: 'disable_show_school',
          value: json['disable_show_school'],
          isReverse: true,
        ),
      ],
      list3 = [
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.live_playback'),
          key: 'live_playback',
          value: json['live_playback'],
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.charge_video'),
          key: 'charge_video',
          value: json['charge_video'],
        ),
        SpaceSettingModel(
          name: tr('ui_metadata.privacy.lesson_video'),
          key: 'lesson_video',
          value: json['lesson_video'],
        ),
      ];
}
