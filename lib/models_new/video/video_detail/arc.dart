import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';
import 'package:pilinarafuture/models_new/video/video_detail/stat.dart';

class Arc {
  int? aid;
  String? pic;
  String? title;
  int? pubdate;
  int? duration;
  Owner? author;
  VideoStat? stat;
  Dimension? dimension;

  Arc({
    this.aid,
    this.pic,
    this.title,
    this.pubdate,
    this.duration,
    this.author,
    this.stat,
    this.dimension,
  });

  factory Arc.fromJson(Map<String, dynamic> json) => Arc(
    aid: json['aid'] as int?,
    pic: json['pic'] as String?,
    title: json['title'] as String?,
    pubdate: json['pubdate'] as int?,
    duration: json['duration'] as int?,
    author: json.object('author', Owner.fromJson),
    stat: json.object('stat', VideoStat.fromJson),
    dimension: json.object('dimension', Dimension.fromJson),
  );
}
