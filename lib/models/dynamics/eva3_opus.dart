import 'package:pilinarafuture/domain/json_fields.dart';

class Eva3Opus {
  Eva3OpusInfo? info;

  Eva3Opus.fromJson(Map<String, dynamic> json)
    : info = json.object('info', Eva3OpusInfo.fromJson);
}

class Eva3OpusInfo {
  String? opusId;
  String? title;
  String? content;
  String? jumpUrl;
  String? authorName;
  String? view;
  String? reply;
  List<Eva3OpusPic>? pics;
  String? badge;
  String? cardType;

  Eva3OpusInfo.fromJson(Map<String, dynamic> json)
    : opusId = json['opus_id'] as String?,
      title = json['title'] as String?,
      content = json['content'] as String?,
      jumpUrl = json['jump_url'] as String?,
      authorName = json['author_name'] as String?,
      view = json['view'] as String?,
      reply = json['reply'] as String?,
      pics = json.objects('pics', Eva3OpusPic.fromJson),
      badge = json['badge'] as String?,
      cardType = json['card_type'] as String?;
}

class Eva3OpusPic {
  String? src;
  String? width;
  String? height;
  double? size;
  String? srcDark;
  bool? isLivePhoto;
  String? liveVideoUrl;
  int? liveVideoSize;

  Eva3OpusPic.fromJson(Map<String, dynamic> json)
    : src = json['src'] as String?,
      width = json['width'] as String?,
      height = json['height'] as String?,
      size = (json['size'] as num?)?.toDouble(),
      srcDark = json['src_dark'] as String?,
      isLivePhoto = json['is_live_photo'] as bool?,
      liveVideoUrl = json['live_video_url'] as String?,
      liveVideoSize = json['live_video_size'] as int?;
}
