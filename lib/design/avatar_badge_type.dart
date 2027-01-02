import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/design/theme/colors.dart';
import 'package:material_ui/material_ui.dart';

enum BadgeType {
  none(),
  vip('models.badgeType.vip'),
  person('models.badgeType.person', BiliColors.yellow),
  institution('models.badgeType.institution', Colors.lightBlueAccent);

  String? get desc => _descKey == null ? null : tr(_descKey);
  final String? _descKey;
  final Color? color;
  const BadgeType([this._descKey, this.color]);
}
