import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum ReplySortType implements EnumWithLabel {
  time(
    'models.replySortType.time.desc',
    'models.replySortType.time.descShort',
    labelKey: 'models.replySortType.time.label',
  ),
  hot(
    'models.replySortType.hot.desc',
    'models.replySortType.hot.descShort',
    labelKey: 'models.replySortType.hot.label',
  ),
  select(
    'models.replySortType.select.desc',
    'models.replySortType.select.descShort',
  );

  @override
  String get label => _labelKey == null ? '' : tr(_labelKey);
  final String? _labelKey;
  String get desc => tr(_descKey);
  final String _descKey;
  String get descShort => tr(_descShortKey);
  final String _descShortKey;
  const ReplySortType(this._descKey, this._descShortKey, {String? labelKey})
    : _labelKey = labelKey;
}
