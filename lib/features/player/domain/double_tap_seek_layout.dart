import 'dart:math' as math;

import 'package:pilinarafuture/features/player/domain/double_tap_type.dart';

class DoubleTapSeekLayout {
  static const int defaultBackwardPercent = 25;
  static const int defaultForwardPercent = 25;
  static const int minSidePercent = 1;
  static const int maxSidePercent = 40;
  static const int minCenterPercent = 20;

  const DoubleTapSeekLayout({
    required this.backwardPercent,
    required this.forwardPercent,
  });

  final int backwardPercent;
  final int forwardPercent;

  int get centerPercent => 100 - backwardPercent - forwardPercent;

  double get backwardFraction => backwardPercent / 100;

  double get centerFraction => centerPercent / 100;

  double get forwardFraction => forwardPercent / 100;

  static const defaults = DoubleTapSeekLayout(
    backwardPercent: defaultBackwardPercent,
    forwardPercent: defaultForwardPercent,
  );

  /// Both directions have the same limits. Preserve fractional deltas during
  /// a drag and round only when publishing percentages or saving the pair.
  static double clampSide(double value, double opposite) {
    final safe = opposite.clamp(minSidePercent, maxSidePercent);
    final limit = math.min(maxSidePercent, 100 - minCenterPercent - safe);
    return value.clamp(minSidePercent, limit).toDouble();
  }

  factory DoubleTapSeekLayout.normalize({
    required int backwardPercent,
    required int forwardPercent,
  }) {
    final backward = clampSide(
      backwardPercent.toDouble(),
      forwardPercent.toDouble(),
    ).round();
    return DoubleTapSeekLayout(
      backwardPercent: backward,
      forwardPercent: clampSide(
        forwardPercent.toDouble(),
        backward.toDouble(),
      ).round(),
    );
  }

  SeekZoneDraft get draft => (
    backward: backwardPercent.toDouble(),
    forward: forwardPercent.toDouble(),
  );

  DoubleTapType resolveType({
    required double tapPosition,
    required double width,
  }) {
    if (!width.isFinite || !tapPosition.isFinite || width <= 0) {
      return DoubleTapType.center;
    }
    final backwardWidth = width * backwardFraction;
    if (tapPosition < backwardWidth) {
      return DoubleTapType.left;
    }
    final forwardStart = width * (1 - forwardFraction);
    if (tapPosition >= forwardStart) {
      return DoubleTapType.right;
    }
    return DoubleTapType.center;
  }
}

typedef SeekZoneDraft = ({double backward, double forward});

extension SeekZoneAdjustment on SeekZoneDraft {
  double get center => 100 - backward - forward;
  DoubleTapSeekLayout get layout => DoubleTapSeekLayout.normalize(
    backwardPercent: backward.round(),
    forwardPercent: forward.round(),
  );
  SeekZoneDraft adjust({required bool left, required double value}) {
    if (!value.isFinite) return this;
    return left
        ? (
            backward: DoubleTapSeekLayout.clampSide(value, forward),
            forward: forward,
          )
        : (
            backward: backward,
            forward: DoubleTapSeekLayout.clampSide(value, backward),
          );
  }
}
