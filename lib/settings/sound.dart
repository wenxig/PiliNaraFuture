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
  double get playerVolume => read(K.playerVolume);
  double get maxVolume => read(K.maxVolume);

  /// Both values are ratios. Commit the cap and any clamp to the current
  /// desktop volume in a single box operation, also during live playback.
  Future<void> setVolumeLimit(double limit) {
    if (!limit.isFinite || limit < 1 || limit > 3) {
      throw ArgumentError.value(limit);
    }
    return writeAll([
      if (desktopVolume > limit) K.desktopVolume.to(limit),
      K.maxVolume.to(limit),
    ]);
  }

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
