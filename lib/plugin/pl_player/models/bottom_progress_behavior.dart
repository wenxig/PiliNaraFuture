import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum BtmProgressBehavior implements EnumWithLabel {
  alwaysShow('player.bottomProgress.alwaysShow'),
  alwaysHide('player.bottomProgress.alwaysHide'),
  onlyShowFullScreen('player.bottomProgress.onlyShowFullScreen'),
  onlyHideFullScreen('player.bottomProgress.onlyHideFullScreen');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const BtmProgressBehavior(this._labelKey);
}
