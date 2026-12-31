import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum UserOrderType implements EnumWithLabel {
  def('models.userOrderType.def', 0, ''),
  fansDesc('models.userOrderType.fansDesc', 0, 'fans'),
  fansAsc('models.userOrderType.fansAsc', 1, 'fans'),
  levelDesc('models.userOrderType.levelDesc', 0, 'level'),
  levelAsc('models.userOrderType.levelAsc', 1, 'level');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  final int orderSort;
  final String order;
  const UserOrderType(this._labelKey, this.orderSort, this.order);
}

enum UserType implements EnumWithLabel {
  all('models.userType.all'),
  up('models.userType.up'),
  common('models.userType.common'),
  verified('models.userType.verified');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const UserType(this._labelKey);
}
