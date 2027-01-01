import 'package:flutter/widgets.dart' show ScrollController, ScrollPosition;

import 'package:pilinarafuture/design/motion/tokens.dart';

extension ScrollMotion on ScrollPosition {
  bool jumpForDistance(double distance) =>
      !hasViewportDimension ||
      distance.abs() >= viewportDimension * 7 ||
      AppMotion.reduced ||
      AppMotion.duration(context.storageContext) == Duration.zero;
}

extension ScrollControllerExt on ScrollController {
  Future<void> animToTop() => animTo(0);

  Future<void> animTo(
    double offset, {
    Duration duration = const Duration(milliseconds: 500),
  }) async {
    final moving = <Future<void>>[];
    for (final p in positions.toList()) {
      if (!p.hasPixels || p.pixels == offset) continue;
      if (duration <= Duration.zero || p.jumpForDistance(offset - p.pixels)) {
        p.jumpTo(offset);
      } else {
        moving.add(
          p.animateTo(offset, duration: duration, curve: AppMotion.out),
        );
      }
    }
    if (moving.isNotEmpty) await Future.wait(moving);
  }

  void jumpToTop() {
    if (!hasClients) return;
    jumpTo(0);
  }
}
