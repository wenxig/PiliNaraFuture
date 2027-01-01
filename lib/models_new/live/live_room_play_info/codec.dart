import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/url_info.dart';

class CodecItem {
  String? codecName;
  LiveQuality currentQn;
  List<LiveQuality> acceptQn;
  String baseUrl;
  List<UrlInfo> urlInfo;

  CodecItem.fromJson(
    Map<String, dynamic> json,
    List<LiveQuality>? liveQn,
  ) : codecName = json['codec_name'] as String?,
      currentQn = LiveQuality.fromFormat(json['current_qn'] as int, liveQn),
      acceptQn = (json['accept_qn'] as List)
          .map((e) => LiveQuality.fromFormat(e as int, liveQn))
          .toList(),
      baseUrl = json['base_url'] as String,
      urlInfo = (json['url_info'] as List<dynamic>)
          .map((e) => UrlInfo.fromJson(e as Map<String, dynamic>))
          .toList();
}
