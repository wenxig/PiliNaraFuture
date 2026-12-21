import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/pages/fav/article/view.dart';
import 'package:pilinarafuture/pages/fav/cheese/view.dart';
import 'package:pilinarafuture/pages/fav/note/view.dart';
import 'package:pilinarafuture/pages/fav/pgc/view.dart';
import 'package:pilinarafuture/pages/fav/topic/view.dart';
import 'package:pilinarafuture/pages/fav/video/view.dart';
import 'package:material_ui/material_ui.dart';

enum FavTabType {
  video('models.favTabType.video', FavVideoPage()),
  bangumi('models.favTabType.bangumi', FavPgcPage(type: 1)),
  cinema('models.favTabType.cinema', FavPgcPage(type: 2)),
  article('models.favTabType.article', FavArticlePage()),
  note('models.favTabType.note', FavNotePage()),
  topic('models.favTabType.topic', FavTopicPage()),
  cheese('models.favTabType.cheese', FavCheesePage());

  String get title => tr(_titleKey);
  final String _titleKey;
  final Widget page;
  const FavTabType(this._titleKey, this.page);
}
