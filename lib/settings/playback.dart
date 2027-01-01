import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';
import 'package:pilinarafuture/models/common/super_resolution_type.dart';
import 'package:pilinarafuture/models/common/video/play_repeat.dart';
import 'package:pilinarafuture/plugin/pl_player/models/audio_output_type.dart';
import 'package:pilinarafuture/plugin/pl_player/models/hwdec_type.dart';
import 'package:pilinarafuture/settings/settings.dart';

extension PlaybackSettings on Settings {
  String get hardwareDecoding => stored(K.hardwareDecoding) ?? HwDecType.kHwdec;

  String? get videoDecoder => read(K.enableHA) ? hardwareDecoding : null;

  /// Short clips used the plugin's conservative automatic selection on Android.
  /// A user-selected decoder or an explicit opt-out takes precedence everywhere.
  String? get secondaryVideoDecoder {
    if (!read(K.enableHA)) return null;
    return stored(K.hardwareDecoding) ??
        (isAndroid ? HwDecType.autoSafe.hwdec : HwDecType.auto.hwdec);
  }

  String get autosync => (stored(K.autosync) ?? (isAndroid ? '30' : '0'));

  SuperResolutionType get superResolutionType =>
      choice(K.superResolutionType, SuperResolutionType.disable);

  String get audioOutput => stored(K.audioOutput) ?? AudioOutput.defaultValue;

  PlayRepeat get audioPlayMode => choice(K.audioPlayMode, PlayRepeat.listOrder);

  SkipType get pgcSkipType => choice(K.pgcSkipType, SkipType.skipOnce);

  int _videoPictureParameter(StoredKey<int> key) =>
      (stored(key) ?? 0).clamp(-100, 100);

  int get videoBrightness => _videoPictureParameter(K.videoBrightness);

  int get videoContrast => _videoPictureParameter(K.videoContrast);

  int get videoSaturation => _videoPictureParameter(K.videoSaturation);

  int get videoGamma => _videoPictureParameter(K.videoGamma);

  int get videoHue => _videoPictureParameter(K.videoHue);

  int get audioDelayMs => (stored(K.audioDelayMs) ?? 0).clamp(-1000, 1000);

  Map<String, String> initBuffer([double playbackSpeed = 1]) => _buffer(
    megabytes: read(K.bufferSize),
    seconds: read(K.bufferSec) * playbackSpeed,
    live: false,
  );

  Map<String, String> initLiveBuffer() {
    final size = read(K.liveBufferSize);
    return _buffer(
      megabytes: size > 0 ? size : read(K.bufferSize) * 2,
      seconds: read(K.liveBufferSec),
      live: true,
    );
  }

  Map<String, String> _buffer({
    required double megabytes,
    required double seconds,
    required bool live,
  }) {
    final bytes = (megabytes * 0x100000).toStringAsFixed(0);
    return {
      'cache': 'yes',
      if (!live || seconds > 0) ...{
        'cache-secs': seconds.toStringAsFixed(3),
        'demuxer-hysteresis-secs': (seconds / 1.5).toStringAsFixed(3),
      },
      'demuxer-max-bytes': bytes,
      'demuxer-max-back-bytes': live ? '0' : bytes,
    };
  }
}
