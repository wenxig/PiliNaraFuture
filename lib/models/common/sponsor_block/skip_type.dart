import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum SkipType implements EnumWithLabel {
  alwaysSkip('models.skipType.alwaysSkip'),
  skipOnce('models.skipType.skipOnce'),
  skipManually('models.skipType.skipManually'),
  showOnly('models.skipType.showOnly'),
  disable('models.skipType.disable');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const SkipType(this._labelKey);
}
