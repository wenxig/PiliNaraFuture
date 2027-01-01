import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/common/video/video_decode_type.dart';
import 'package:pilinarafuture/settings/settings.dart';

extension StreamSettings on Settings {
  int get defaultVideoQa =>
      stored(K.defaultVideoQa) ?? VideoQuality.super8k.code;

  int get defaultVideoQaCellular =>
      stored(K.defaultVideoQaCellular) ?? VideoQuality.high1080.code;

  int? get defaultVideoQaHalfScreen {
    final val = stored(K.defaultVideoQaHalfScreen);
    if (val == null || val == -1) return null;
    return val;
  }

  Set<int> get blockedVideoQualities =>
      stored(K.blockedVideoQualities)?.toSet() ?? const {};

  int get defaultAudioQa => stored(K.defaultAudioQa) ?? AudioQuality.hiRes.code;

  int get defaultAudioQaCellular =>
      stored(K.defaultAudioQaCellular) ?? AudioQuality.k192.code;

  List<VideoDecodeFormatType>? _formats(StoredKey<List<String>> key) =>
      stored(key)?.map(VideoDecodeFormatType.values.byName).toList();
  List<VideoDecodeFormatType> get preferCodecs =>
      _formats(K.preferCodecs) ?? const [.AVC, .AV1];

  List<VideoDecodeFormatType> get preferCodecsCellular =>
      _formats(K.preferCodecsCellular) ?? preferCodecs;

  int get liveQuality => stored(K.liveQuality) ?? LiveQuality.origin.code;

  int get liveQualityCellular =>
      stored(K.liveQualityCellular) ?? LiveQuality.superHD.code;
}
