import 'package:pilinarafuture/i18n/strings.dart';

enum FavOrderType {
  mtime('models.favOrderType.mtime'),
  view('models.favOrderType.view'),
  pubtime('models.favOrderType.pubtime');

  String get label => tr(_labelKey);
  final String _labelKey;

  const FavOrderType(this._labelKey);
}
