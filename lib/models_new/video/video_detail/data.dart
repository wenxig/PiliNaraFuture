import 'package:flutter/foundation.dart' show kDebugMode;

import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/video/video_detail/argue_info.dart';
import 'package:pilinarafuture/models_new/video/video_detail/desc_v2.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/models_new/video/video_detail/rights.dart';
import 'package:pilinarafuture/models_new/video/video_detail/staff.dart';
import 'package:pilinarafuture/models_new/video/video_detail/stat.dart';
import 'package:pilinarafuture/models_new/video/video_detail/ugc_season.dart';
import 'package:pilinarafuture/utils/parse_string.dart';

/// A response snapshot may change title, chapters or statistics while the
/// current CID stays the same. Snapshot identity is distinct from media ID.
class VideoDetailData {
  String? bvid;
  int? aid;
  int? videos;
  int? copyright;
  String? pic;
  String? title;
  int? pubdate;
  int? ctime;
  String? desc;
  List<DescV2>? descV2;
  int? duration;
  Rights? rights;
  Owner? owner;
  VideoStat? stat;
  ArgueInfo? argueInfo;
  int? cid;
  Dimension? dimension;
  int? seasonId;
  bool? isUpowerExclusive;
  List<Part>? pages;
  UgcSeason? ugcSeason;
  List<Staff>? staff;
  String? redirectUrl;
  bool get hasSeason =>
      ugcSeason?.sections?.any((s) => s.episodes?.isNotEmpty == true) == true;

  bool get hasParts => pages != null && pages!.length > 1;

  bool get hasSeasonOrParts => hasSeason || hasParts;

  SeasonInfo? seasonInfo(int index) {
    if (ugcSeason != null) {
      try {
        return SeasonInfo(
          index: index,
          id: ugcSeason!.id!,
          title: ugcSeason!.title!,
          cover: ugcSeason!.cover!,
          mid: owner!.mid!,
          uname: owner!.name!,
        );
      } catch (_) {
        if (kDebugMode) rethrow;
      }
    }

    return null;
  }

  VideoDetailData({
    this.bvid,
    this.aid,
    this.videos,
    this.copyright,
    this.pic,
    this.title,
    this.pubdate,
    this.ctime,
    this.desc,
    this.descV2,
    this.duration,
    this.rights,
    this.owner,
    this.stat,
    this.argueInfo,
    this.cid,
    this.dimension,
    this.seasonId,
    this.isUpowerExclusive,
    this.pages,
    this.ugcSeason,
    this.staff,
    this.redirectUrl,
  });

  factory VideoDetailData.fromJson(Map<String, dynamic> json) =>
      VideoDetailData(
        bvid: json['bvid'] as String?,
        aid: json['aid'] as int?,
        videos: json['videos'] as int?,
        copyright: json['copyright'] as int?,
        pic: json['pic'] as String?,
        title: json['title'] as String?,
        pubdate: json['pubdate'] as int?,
        ctime: json['ctime'] as int?,
        desc: json['desc'] as String?,
        descV2: json.objects('desc_v2', DescV2.fromJson),
        duration: json['duration'] as int?,
        rights: json.object('rights', Rights.fromJson),
        owner: json.object('owner', Owner.fromJson),
        stat: json.object('stat', VideoStat.fromJson),
        argueInfo: json.object('argue_info', ArgueInfo.fromJson),
        cid: json['cid'] as int?,
        dimension: json.object('dimension', Dimension.fromJson),
        seasonId: json['season_id'] as int?,
        isUpowerExclusive: json['is_upower_exclusive'] as bool?,
        pages: json.objects('pages', Part.fromJson),
        ugcSeason: json.object('ugc_season', UgcSeason.fromJson),
        staff: json.objects('staff', Staff.fromJson),
        redirectUrl: nonNullOrEmptyString(json['redirect_url'] as String?),
      );
}
