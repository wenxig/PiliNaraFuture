import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum MineTabType implements EnumWithLabel {
  favorite('models.mineTabType.favorite'),
  history('models.mineTabType.history'),
  later('models.mineTabType.later'),
  sub('models.mineTabType.sub');

  static const Set<MineTabType> kDefault = {.history, .favorite, .later};

  @override
  String get label => tr(_labelKey);
  final String _labelKey;

  const MineTabType(this._labelKey);
}
