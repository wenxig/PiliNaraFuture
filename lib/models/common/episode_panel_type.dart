import 'package:pilinarafuture/i18n/strings.dart';

enum EpisodeType {
  part('models.episodeType.part'),
  season('models.episodeType.season'),
  pgc('models.episodeType.pgc');

  String get title => tr(_titleKey);
  final String _titleKey;
  const EpisodeType(this._titleKey);
}
