import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models_new/live/live_room_play_info/stream.dart';

class Playurl {
  late List<Stream> stream;

  Playurl({
    required this.stream,
  });

  Playurl.fromJson(Map<String, dynamic> json) {
    final liveQn = json.objects('g_qn_desc', LiveQuality.fromJson);
    stream = (json['stream'] as List<dynamic>)
        .map((e) => Stream.fromJson(e as Map<String, dynamic>, liveQn))
        .toList();
  }
}
