import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum SuperResolutionType with EnumWithLabel {
  disable('models.superResolutionType.disable'),
  efficiency('models.superResolutionType.efficiency'),
  quality('models.superResolutionType.quality');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const SuperResolutionType(this._labelKey);
}
