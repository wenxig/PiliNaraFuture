import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum VideoPubTimeType implements EnumWithLabel {
  all('models.videoPubTimeType.all'),
  day('models.videoPubTimeType.day'),
  week('models.videoPubTimeType.week'),
  halfYear('models.videoPubTimeType.halfYear');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const VideoPubTimeType(this._labelKey);
}

enum VideoDurationType implements EnumWithLabel {
  all('models.videoDurationType.all'),
  tenMins('models.videoDurationType.tenMins'),
  halfHour('models.videoDurationType.halfHour'),
  hour('models.videoDurationType.hour'),
  hourPlus('models.videoDurationType.hourPlus');

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  const VideoDurationType(this._labelKey);
}

enum VideoZoneType implements EnumWithLabel {
  all('models.videoZoneType.all'),
  douga('models.videoZoneType.douga', tids: 1),
  anime('models.videoZoneType.anime', tids: 13),
  guochuang('models.videoZoneType.guochuang', tids: 167),
  music('models.videoZoneType.music', tids: 3),
  dance('models.videoZoneType.dance', tids: 129),
  game('models.videoZoneType.game', tids: 4),
  knowledge('models.videoZoneType.knowledge', tids: 36),
  tech('models.videoZoneType.tech', tids: 188),
  sports('models.videoZoneType.sports', tids: 234),
  car('models.videoZoneType.car', tids: 223),
  life('models.videoZoneType.life', tids: 160),
  food('models.videoZoneType.food', tids: 221),
  animal('models.videoZoneType.animal', tids: 217),
  kichiku('models.videoZoneType.kichiku', tids: 119),
  fashion('models.videoZoneType.fashion', tids: 115),
  info('models.videoZoneType.info', tids: 202),
  ent('models.videoZoneType.ent', tids: 5),
  cinephile('models.videoZoneType.cinephile', tids: 181),
  documentary('models.videoZoneType.documentary', tids: 177),
  movie('models.videoZoneType.movie', tids: 23),
  tv('models.videoZoneType.tv', tids: 11);

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  final int? tids;
  const VideoZoneType(this._labelKey, {this.tids});
}

// 搜索类型为视频、专栏及相簿时
enum ArchiveFilterType {
  totalrank('models.archiveFilterType.totalrank'),
  click('models.archiveFilterType.click'),
  pubdate('models.archiveFilterType.pubdate'),
  dm('models.archiveFilterType.dm'),
  stow('models.archiveFilterType.stow'),
  scores('models.archiveFilterType.scores');

  // 专栏
  // attention('最多喜欢'),

  String get desc => tr(_descKey);
  final String _descKey;
  const ArchiveFilterType(this._descKey);
}
