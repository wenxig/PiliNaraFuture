import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum DynamicBadgeMode implements EnumWithLabel {
  hidden('models.dynamicBadgeMode.hidden'),
  point('models.dynamicBadgeMode.point'),
  number('models.dynamicBadgeMode.number');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const DynamicBadgeMode(this._labelKey);
}
