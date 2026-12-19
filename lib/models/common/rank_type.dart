import 'package:pilinarafuture/i18n/strings.dart';

enum RankType {
  all('models.rankType.all', rid: 0),
  anime('models.rankType.anime', seasonType: 1),
  guochuang('models.rankType.guochuang', seasonType: 4),
  douga('models.rankType.douga', rid: 1005),
  music('models.rankType.music', rid: 1003),
  dance('models.rankType.dance', rid: 1004),
  game('models.rankType.game', rid: 1008),
  knowledge('models.rankType.knowledge', rid: 1010),
  tech('models.rankType.tech', rid: 1012),
  sports('models.rankType.sports', rid: 1018),
  car('models.rankType.car', rid: 1013),
  food('models.rankType.food', rid: 1020),
  animal('models.rankType.animal', rid: 1024),
  kichiku('models.rankType.kichiku', rid: 1007),
  fashion('models.rankType.fashion', rid: 1014),
  ent('models.rankType.ent', rid: 1002),
  cinephile('models.rankType.cinephile', rid: 1001),
  documentary('models.rankType.documentary', seasonType: 3),
  movie('models.rankType.movie', seasonType: 2),
  tv('models.rankType.tv', seasonType: 5),
  variety('models.rankType.variety', seasonType: 7);

  String get label => tr(_labelKey);
  final String _labelKey;
  final int? rid;
  final int? seasonType;
  const RankType(this._labelKey, {this.rid, this.seasonType});
}
