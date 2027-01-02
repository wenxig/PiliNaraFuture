import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum BarHideType with EnumWithLabel {
  instant('models.barHideType.instant'),
  sync('models.barHideType.sync');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const BarHideType(this._labelKey);
}
