import 'package:pilinarafuture/i18n/strings.dart';

import 'package:material_ui/material_ui.dart' show Alignment;

enum UserInfoType {
  fan('models.userInfoType.fan', .centerLeft),
  follow('models.userInfoType.follow', .center),
  like('models.userInfoType.like', .centerRight);

  String get title => tr(_titleKey);
  final String _titleKey;
  final Alignment alignment;

  const UserInfoType(this._titleKey, this.alignment);
}
