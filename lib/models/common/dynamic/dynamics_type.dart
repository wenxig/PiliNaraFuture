import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum DynamicsTabType implements EnumWithLabel {
  all('models.dynamicsTabType.all'),
  video('models.dynamicsTabType.video'),
  pgc('models.dynamicsTabType.pgc'),
  article('models.dynamicsTabType.article'),
  up('UP');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const DynamicsTabType(this._labelKey);
}
