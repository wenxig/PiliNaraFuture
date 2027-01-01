import 'package:pilinarafuture/i18n/strings.dart';

/// Immutable wire snapshot. Values absent from the response must remain
/// null until explicitly edited, including when a toggle is undone.
final class SpaceSettingModel {
  SpaceSettingModel(
    Map<String, dynamic> data,
    this.key, {
    this.isReverse = false,
  }) : value = data[key] as int?;

  final String key;
  final int? value;
  final bool isReverse;
  String get name => tr('ui_metadata.privacy.$key');
  bool get boolVal => value == (isReverse ? 0 : 1);
  int encode(bool visible) => visible != isReverse ? 1 : 0;
}

final class Privacy {
  final List<SpaceSettingModel> list1;
  final List<SpaceSettingModel> list2;
  final List<SpaceSettingModel> list3;

  List<List<SpaceSettingModel>> get sections => [list1, list2, list3];
  Iterable<SpaceSettingModel> get fields => sections.expand((group) => group);

  Privacy.fromJson(Map<String, dynamic> json)
    : list1 = List.unmodifiable([
        SpaceSettingModel(json, 'fav_video'),
        SpaceSettingModel(json, 'bangumi'),
        SpaceSettingModel(json, 'comic'),
        SpaceSettingModel(json, 'coins_video'),
        SpaceSettingModel(json, 'likes_video'),
        SpaceSettingModel(json, 'played_game'),
        SpaceSettingModel(json, 'dress_up'),
        SpaceSettingModel(json, 'disable_following', isReverse: true),
        SpaceSettingModel(json, 'disable_show_fans', isReverse: true),
      ]),
      list2 = List.unmodifiable([
        SpaceSettingModel(json, 'close_space_medal', isReverse: true),
        SpaceSettingModel(json, 'only_show_wearing', isReverse: true),
        SpaceSettingModel(json, 'disable_show_school', isReverse: true),
      ]),
      list3 = List.unmodifiable([
        SpaceSettingModel(json, 'live_playback'),
        SpaceSettingModel(json, 'charge_video'),
        SpaceSettingModel(json, 'lesson_video'),
      ]);
}
