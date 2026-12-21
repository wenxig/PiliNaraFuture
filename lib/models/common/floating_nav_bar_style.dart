import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/common/enum_with_label.dart';

/// 悬浮底栏（FloatingNavigationBar）的显示样式。
enum FloatingNavBarStyle implements EnumWithLabel {
  iconAndLabel('models.floatingNavBarStyle.iconAndLabel'),
  iconOnly('models.floatingNavBarStyle.iconOnly'),
  labelOnly('models.floatingNavBarStyle.labelOnly');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;

  const FloatingNavBarStyle(this._labelKey);
}
