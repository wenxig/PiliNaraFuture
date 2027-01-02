import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum PlayRepeat implements EnumWithLabel {
  pause('player.repeat.pause'),
  listOrder('player.repeat.listOrder'),
  singleCycle('player.repeat.singleCycle'),
  listCycle('player.repeat.listCycle'),
  autoPlayRelated('player.repeat.autoPlayRelated');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const PlayRepeat(this._labelKey);
}
