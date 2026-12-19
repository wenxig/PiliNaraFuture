import 'package:pilinarafuture/i18n/strings.dart';

import 'package:material_ui/material_ui.dart' show IconData, Icons;

enum StatType {
  view(Icons.remove_red_eye_outlined, 'models.statType.view'),
  danmaku(Icons.subtitles_outlined, 'models.statType.danmaku'),
  like(Icons.thumb_up_outlined, 'models.statType.like'),
  reply(Icons.comment_outlined, 'models.statType.reply'),
  follow(Icons.favorite_border, 'models.statType.follow'),
  play(Icons.play_circle_outlined, 'models.statType.play'),
  listen(Icons.headset_outlined, 'models.statType.listen');

  final IconData iconData;
  String get label => tr(_labelKey);
  final String _labelKey;
  const StatType(this.iconData, this._labelKey);
}
