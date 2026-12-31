import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum HomeTabType implements EnumWithLabel {
  live('models.homeTabType.live'),
  rcmd('models.homeTabType.rcmd'),
  hot('models.homeTabType.hot'),
  rank('models.homeTabType.rank'),
  bangumi('models.homeTabType.bangumi'),
  cinema('models.homeTabType.cinema');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const HomeTabType(this._labelKey);
}
