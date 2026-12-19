import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum UpPanelPosition implements EnumWithLabel {
  top('models.upPanelPosition.top'),
  leftFixed('models.upPanelPosition.leftFixed'),
  rightFixed('models.upPanelPosition.rightFixed'),
  leftDrawer('models.upPanelPosition.leftDrawer'),
  rightDrawer('models.upPanelPosition.rightDrawer');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const UpPanelPosition(this._labelKey);
}
