import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/settings/settings.dart';

typedef SoundFilters = ({
  String config,
  int targetLufs,
  int strength,
  String fallback,
});

extension SoundSettings on Settings {
  String get audioNormalization => read(K.audioNormalization);
  String get lastEnabledAudioNormalization {
    final mode = stored(K.lastEnabledAudioNormalization);
    return mode == null ||
            mode.isEmpty ||
            mode == AudioNormalization.disableCode
        ? AudioNormalization.bewlyCode
        : mode;
  }

  String get fallbackNormalization => read(K.fallbackNormalization);
  int get loudnessTarget =>
      (stored(K.loudnessTarget) ?? AudioNormalization.defaultTargetLufs).clamp(
        AudioNormalization.minTargetLufs,
        AudioNormalization.maxTargetLufs,
      );
  int get loudnessStrength =>
      (stored(K.loudnessStrength) ?? AudioNormalization.defaultStrength).clamp(
        AudioNormalization.minStrength,
        AudioNormalization.maxStrength,
      );
  bool get showPlayerLoudnessBtn => read(K.showPlayerLoudnessBtn);
  double get desktopVolume => read(K.desktopVolume);

  SoundFilters get filters => (
    config: audioNormalization,
    targetLufs: loudnessTarget,
    strength: loudnessStrength,
    fallback: fallbackNormalization,
  );

  /// A multi-key edit produces one set of effective decoder filters, even
  /// though the underlying box reports each changed key individually.
  void Function() observeFilters(void Function(SoundFilters) apply) {
    var last = filters;
    void refresh() {
      final next = filters;
      if (next == last) return;
      last = next;
      apply(next);
    }

    return observe({
      K.audioNormalization: refresh,
      K.fallbackNormalization: refresh,
      K.loudnessTarget: refresh,
      K.loudnessStrength: refresh,
    });
  }
}
