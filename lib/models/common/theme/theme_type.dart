import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum ThemeType implements EnumWithLabel {
  light('models.themeType.light'),
  dark('models.themeType.dark'),
  system('models.themeType.system');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const ThemeType(this._labelKey);
}
