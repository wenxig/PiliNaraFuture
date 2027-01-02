import 'dart:ui';

import 'package:pilinarafuture/settings/layout_defaults.dart';
import 'package:pilinarafuture/settings/settings.dart';

extension DisplaySettings on Settings {
  List<double>? _dimensions(StoredKey<List<num>> key, {bool signed = false}) {
    final pair = stored(key);
    if (pair == null ||
        pair.length != 2 ||
        !pair.every((v) => v.isFinite && (signed || v > 0))) {
      return null;
    }
    return [pair.first.toDouble(), pair.last.toDouble()];
  }

  List<double> get dynamicDetailRatio =>
      _dimensions(K.dynamicDetailRatio) ?? [60, 40];

  double? get videoPaneRatio {
    final value = stored(K.videoPaneRatio);
    return value is num && value.isFinite && value > 0 && value < 1
        ? value.toDouble()
        : null;
  }

  Future<void> saveVideoPaneRatio(double? ratio) =>
      write(K.videoPaneRatio.optional(ratio));

  Future<void> saveVideoPaneShowDragHandle(bool value) =>
      write(K.videoPaneShowDragHandle.to(value));

  double get refreshDisplacement =>
      (stored(K.refreshDisplacement)?.toDouble() ?? (isMobile ? 20.0 : 40.0));

  double get sideBarThreshold =>
      stored(K.sideBarThreshold)?.toDouble() ?? 600.0;

  double get touchSlopH =>
      stored(K.touchSlopH)?.toDouble() ?? deviceTouchSlop + 6.0;

  Size get windowSize {
    final pair = _dimensions(K.windowSize);
    return pair == null ? const Size(1180, 720) : Size(pair.first, pair.last);
  }

  List<double>? get windowPosition =>
      _dimensions(K.windowPosition, signed: true);
}
