import 'package:pilinarafuture/domain/json_fields.dart';

class Eva3Video {
  Eva3VideoInfo? info;

  Eva3Video.fromJson(Map<String, dynamic> json)
    : info = json.object('info', Eva3VideoInfo.fromJson);
}

class Eva3VideoInfo {
  String? avid;
  String? cid;
  String? epid;
  String? bvid;
  String? cover;
  String? uri;
  String? jumpUrl;
  String? title;
  String? desc;
  List<StatInfo>? statInfos;
  VideoTs? videoTs;

  Eva3VideoInfo.fromJson(Map<String, dynamic> json)
    : avid = json['avid'] as String?,
      cid = json['cid'] as String?,
      epid = json['epid'] as String?,
      bvid = json['bvid'] as String?,
      cover = json['cover'] as String?,
      uri = json['uri'] as String?,
      jumpUrl = json['jump_url'] as String?,
      title = json['title'] as String?,
      desc = json['desc'] as String?,
      statInfos = json.objects('stat_infos', StatInfo.fromJson),
      videoTs = json.object('video_ts', VideoTs.fromJson);
}

class StatInfo {
  String? text;

  StatInfo({this.text});

  factory StatInfo.fromJson(Map<String, dynamic> json) => StatInfo(
    text: json['text'] as String?,
  );
}

class VideoTs {
  String? durationText;

  VideoTs.fromJson(Map<String, dynamic> json)
    : durationText = json['duration_text'] as String?;
}
