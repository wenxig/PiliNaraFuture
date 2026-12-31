import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum ThemeType implements EnumWithLabel {
  light('models.themeType.light'),
  dark('models.themeType.dark'),
  system('models.themeType.system');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const ThemeType(this._labelKey);
}
