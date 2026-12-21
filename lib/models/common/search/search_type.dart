// ignore_for_file: constant_identifier_names

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';

enum SearchType implements EnumWithLabel {
  all('models.searchType.all', api: Api.searchAll),
  // 番剧：media_bangumi,
  media_bangumi('models.searchType.media_bangumi'),
  // 影视：media_ft
  media_ft('models.searchType.media_ft'),
  // 直播间及主播：live
  // live,
  // 直播间：live_room
  live_room('models.searchType.live_room'),
  // 主播：live_user
  // live_user,
  // 话题：topic
  // topic,
  // 用户：bili_user
  bili_user('models.searchType.bili_user'),
  // 专栏：article
  article('models.searchType.article'),
  // 视频：video
  taiwanBangumi('models.searchType.taiwanBangumi'),
  hongKongBangumi('models.searchType.hongKongBangumi'),
  video('models.searchType.video');

  // 相簿：photo
  // photo

  @override
  String get label => tr(_labelKey);
  final String _labelKey;
  final String api;
  const SearchType(this._labelKey, {this.api = Api.searchByType});

  static const List<SearchType> actives = [
    .all,
    .media_bangumi,
    .media_ft,
    .live_room,
    .bili_user,
    .article,
    .taiwanBangumi,
    .hongKongBangumi,
  ];
}
