import 'package:pilinarafuture/i18n/strings.dart';

enum SubtitlePrefType {
  off('models.subtitlePrefType.off'),
  on('models.subtitlePrefType.on'),
  withoutAi('models.subtitlePrefType.withoutAi'),
  auto('models.subtitlePrefType.auto');

  String get desc => tr(_descKey);
  final String _descKey;
  const SubtitlePrefType(this._descKey);
}
