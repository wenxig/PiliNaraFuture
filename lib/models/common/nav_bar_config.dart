import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum NavigationBarType implements EnumWithLabel {
  home('models.navigationBarType.home'),
  dynamics('models.navigationBarType.dynamics'),
  mine('models.navigationBarType.mine'),
  // Appending preserves indices in persisted navBarSort values.
  shorts('models.navigationBarType.shorts');

  static const defaultOrder = [home, dynamics, shorts, mine];

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const NavigationBarType(this._labelKey);
}
