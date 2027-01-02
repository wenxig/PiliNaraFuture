import 'package:pilinarafuture/domain/enum_with_label.dart';
import 'package:pilinarafuture/i18n/strings.dart';

enum ShortsBackgroundMode with EnumWithLabel {
  blurredCover('shorts.background.blurredCover'),
  black('shorts.background.black');

  const ShortsBackgroundMode(this._localeKey);

  final String _localeKey;

  @override
  String get label => tr(_localeKey);
}
