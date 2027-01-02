import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_info_model/result.dart';
import 'package:pilinarafuture/playback/mini_player.dart';

/// Typed view of a video route. The map also carries opaque comment anchors,
/// download context and native objects that cannot be rebuilt from a URL.
/// Read only the fields needed by the selected source.
extension type VideoArguments(Map<Object?, Object?> values) {
  /// A session can consume progress or switch local parts without mutating
  /// Navigator's route snapshot, which may be immutable or reused for replay.
  VideoArguments.session(Map<Object?, Object?> input) : this(Map.of(input));

  VideoType get type => values['videoType'] as VideoType;
  SourceType get source =>
      values['sourceType'] as SourceType? ?? SourceType.normal;
  String get bvid => values['bvid'] as String;
  int get aid => values['aid'] as int;
  int get cid => values['cid'] as int;
  int? get episode => values['epId'] as int?;
  int? get season => values['seasonId'] as int?;
  int? get pgcType => values['pgcType'] as int?;
  PgcInfoModel get catalog => values['pgcItem'] as PgcInfoModel;
  int? get section => values['sectionIndex'] as int?;

  String get heroTag => values['heroTag'] as String;
  String? get coverTag => values['coverTag'] as String?;
  String get cover => values['cover'] as String? ?? '';
  String? get title => values['title'] as String?;
  bool get vertical => values['isVertical'] == true;
  bool get savedForLater =>
      values['viewLater'] as bool? ?? source == SourceType.watchLater;

  BiliDownloadEntryInfo get entry => values['entry'] as BiliDownloadEntryInfo;
  String get directory => values['dirPath'] as String;
  set directory(String value) => values['dirPath'] = value;

  String? get folderTitle => values['favTitle'] as String?;
  bool get owned => values['isOwner'] == true;
  Object? get mediaId => values['mediaId'];
  Object get mediaType => values['mediaType'] ?? source.mediaType!;
  Object? get sort => values['sortField'];
  int? get count => values['count'] as int?;
  bool get descending => values['desc'] == true;
  Object? get anchor => values['oid'];
  bool get continuePlaying => values['isContinuePlaying'] == true;

  // Explicit progress applies to the first part only.
  bool get hasProgress => values['progress'] != null;
  int? takeProgress() => values.remove('progress') as int?;

  // Restored routes can contain a string CID. Identity matching is tolerant,
  // while a new player is initialized only from fully decoded arguments.
  VideoIdentity? get identity => identifyVideo(
    videoType: values['videoType'],
    bvid: values['bvid'],
    cid: values['cid'],
    epId: values['epId'],
    seasonId: values['seasonId'],
  );
}
