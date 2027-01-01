import 'dart:math' show max;

import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';

Duration episodeScrollDuration(double distance, double viewportDimension) {
  final screens = distance.abs() / max(1.0, viewportDimension);
  if (screens <= .5) return AppMotion.feedback;
  if (screens <= 1) return AppMotion.standard;
  return AppMotion.layout;
}

void scrollToEpisode(
  ScrollPosition position,
  double target, {
  required bool animate,
}) {
  final distance = target - position.pixels;
  if (distance == 0) return;
  if (!animate ||
      MediaQuery.disableAnimationsOf(position.context.storageContext)) {
    position.jumpTo(target);
    return;
  }
  position.animateTo(
    target,
    duration: episodeScrollDuration(distance, position.viewportDimension),
    curve: AppMotion.move,
  );
}
