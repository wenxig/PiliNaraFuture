import 'dart:math';

import 'package:pilinarafuture/features/danmaku/domain/merge/models.dart';
import 'package:pilinarafuture/settings/settings.dart';

typedef DanmakuCountStyle = ({
  int position,
  int markThreshold,
  int? enlargeThreshold,
  double logBase,
});

extension CountPresentation on DanmakuCountStyle {
  int? displayCount(int count) => count > markThreshold ? count : null;

  double fontScaleFor(int count) {
    final threshold = enlargeThreshold;
    if (threshold == null || count <= threshold) return 1;
    // Preserve Pakku's rounded 15px baseline and the original source size.
    return (15 * (log(count) / logBase)).round() / 15;
  }
}

typedef DanmakuMergeOptions = ({
  DanmakuMergeConfig rules,
  DanmakuCountStyle style,
});

/// Both the reset action and the playback subscription use this exact set.
/// Reading a snapshot and computing the log denominator happen on a settings
/// change, never for individual items on the rendering path.
abstract final class DanmakuMergePreferences {
  static const keys = <ReadKey<Object>>[
    K.mergeDanmaku,
    K.mergeDanmakuWindowSeconds,
    K.mergeDanmakuMaxDistance,
    K.mergeDanmakuMaxCosine,
    K.mergeDanmakuRepresentativePercent,
    K.mergeDanmakuUsePinyin,
    K.mergeDanmakuCrossMode,
    K.mergeDanmakuSkipSubtitle,
    K.mergeDanmakuSkipAdvanced,
    K.mergeDanmakuSkipBottom,
    K.mergeDanmakuMarkPosition,
    K.mergeDanmakuMarkThreshold,
    K.danmakuEnlarge,
    K.danmakuEnlargeThreshold,
    K.danmakuEnlargeLogBase,
  ];

  static DanmakuMergeOptions read(Settings settings) => (
    rules: DanmakuMergeConfig(
      enabled: settings.read(K.mergeDanmaku),
      windowMs: settings.read(K.mergeDanmakuWindowSeconds) * 1000,
      maxDistance: settings.read(K.mergeDanmakuMaxDistance),
      maxCosine: settings.read(K.mergeDanmakuMaxCosine),
      representativePercent: settings.read(K.mergeDanmakuRepresentativePercent),
      usePinyin: settings.read(K.mergeDanmakuUsePinyin),
      crossMode: settings.read(K.mergeDanmakuCrossMode),
      skipSubtitle: settings.read(K.mergeDanmakuSkipSubtitle),
      skipAdvanced: settings.read(K.mergeDanmakuSkipAdvanced),
      skipBottom: settings.read(K.mergeDanmakuSkipBottom),
    ),
    style: (
      position: settings.read(K.mergeDanmakuMarkPosition),
      markThreshold: settings.read(K.mergeDanmakuMarkThreshold),
      enlargeThreshold: settings.read(K.danmakuEnlarge)
          ? settings.read(K.danmakuEnlargeThreshold)
          : null,
      logBase: log(settings.read(K.danmakuEnlargeLogBase)),
    ),
  );
}
