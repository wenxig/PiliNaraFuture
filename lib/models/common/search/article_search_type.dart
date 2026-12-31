import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum ArticleOrderType implements EnumWithLabel {
  totalrank('models.articleOrderType.totalrank'),
  pubdate('models.articleOrderType.pubdate'),
  click('models.articleOrderType.click'),
  attention('models.articleOrderType.attention'),
  scores('models.articleOrderType.scores');

  String get order => name;
  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const ArticleOrderType(this._labelKey);
}

enum ArticleZoneType implements EnumWithLabel {
  all('models.articleZoneType.all', 0),
  douga('models.articleZoneType.douga', 2),
  game('models.articleZoneType.game', 1),
  cinephile('models.articleZoneType.cinephile', 28),
  life('models.articleZoneType.life', 3),
  interest('models.articleZoneType.interest', 29),
  novel('models.articleZoneType.novel', 16),
  tech('models.articleZoneType.tech', 17),
  note('models.articleZoneType.note', 41);

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  final int categoryId;
  const ArticleZoneType(this._labelKey, this.categoryId);
}
