import 'package:pilinarafuture/i18n/strings.dart';

enum FavTabType {
  video('models.favTabType.video'),
  bangumi('models.favTabType.bangumi'),
  cinema('models.favTabType.cinema'),
  article('models.favTabType.article'),
  note('models.favTabType.note'),
  topic('models.favTabType.topic'),
  cheese('models.favTabType.cheese');

  String get title => tr(_titleKey);
  final String _titleKey;
  const FavTabType(this._titleKey);
}
