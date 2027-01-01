import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode_base.dart';

class Part extends BaseEpisodeItem {
  int? page;
  String? from;
  String? part;
  int? duration;
  String? vid;
  Dimension? dimension;
  int? ctime;
  String? firstFrame;

  Part({
    super.cid,
    this.page,
    this.from,
    this.part,
    this.duration,
    this.vid,
    this.dimension,
    this.ctime,
    this.firstFrame,
    super.badge,
  });

  factory Part.fromJson(Map<String, dynamic> json) => Part(
    cid: json['cid'] as int?,
    page: json['page'] as int?,
    from: json['from'] as String?,
    part: json['part'] as String?,
    duration: json['duration'] as int?,
    vid: json['vid'] as String?,
    dimension: json.object('dimension', Dimension.fromJson),
    ctime: json['ctime'] as int?,
    firstFrame: json['first_frame'] as String?,
    badge: json["badge"] as String?,
  );
}
