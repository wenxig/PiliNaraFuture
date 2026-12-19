import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum BarHideType with EnumWithLabel {
  instant('models.barHideType.instant'),
  sync('models.barHideType.sync');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const BarHideType(this._labelKey);
}
