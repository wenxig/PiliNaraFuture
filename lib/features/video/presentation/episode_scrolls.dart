import 'dart:math' show max;

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/features/video/presentation/episode_offsets.dart';

/// The selected section need not have mounted yet. Commands are fulfilled
/// by its actual scroll position after layout, independent of tab duration,
/// neighbouring pages' attachment order, or the user's animation settings.
final class EpisodeScrolls {
  final _sections = <int, ScrollController>{};
  ({int section, double? Function(ScrollPosition) target, bool animate})?
  _pending;
  bool _queued = false;

  ScrollController controller(int section) => _sections.putIfAbsent(
    section,
    () => ScrollController(
      onAttach: (_) => _schedule(section),
      onDetach: (_) => _schedule(section),
    ),
  );

  void select(int section) {
    if (_pending?.section != section) cancel();
  }

  void cancel() => _pending = null;

  void reveal(
    int section, {
    required double? Function(ScrollPosition) target,
    bool animate = true,
  }) {
    _pending = (section: section, target: target, animate: animate);
    if (_sections[section]?.hasClients == true) _schedule(section);
  }

  void revealHorizontal({
    required int index,
    required int count,
    required bool animate,
    double extent = kPageItemExtent,
    double separator = 0,
  }) {
    if (index < 0 || index >= count) {
      cancel();
      return;
    }
    reveal(
      0,
      animate: animate,
      target: (position) => calcPageItemOffset(
        index: index,
        itemCount: count,
        extent: extent,
        separator: separator,
        viewportDimension: position.viewportDimension,
      ),
    );
  }

  void _schedule(int section) {
    if (_queued || _pending?.section != section) return;
    _queued = true;
    WidgetsBinding.instance
      ..addPostFrameCallback(_resolve)
      ..ensureVisualUpdate();
  }

  void _resolve(Duration _) {
    _queued = false;
    final command = _pending;
    if (command == null) return;
    final position = _sections[command.section]?.positions.singleOrNull;
    if (position == null ||
        !position.hasContentDimensions ||
        !position.hasViewportDimension ||
        !position.hasPixels) {
      return;
    }
    _pending = null;
    final target = command.target(position);
    if (target == null) return;
    scrollToEpisode(
      position,
      target.clamp(position.minScrollExtent, position.maxScrollExtent),
      animate: command.animate,
    );
  }

  void dispose() {
    cancel();
    for (final section in _sections.values) {
      section.dispose();
    }
    _sections.clear();
  }
}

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
