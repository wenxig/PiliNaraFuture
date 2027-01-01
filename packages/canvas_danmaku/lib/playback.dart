import 'dart:math' as math;

import 'package:canvas_danmaku/models/danmaku_content_item.dart';
import 'package:canvas_danmaku/models/danmaku_option.dart';
import 'package:material_ui/material_ui.dart';

/// The key identifies one occurrence, independently of its displayed text.
typedef TimedDanmaku<T> = ({
  Object key,
  int startMs,
  DanmakuContentItem<T> content,
});

/// Cues are ordered by media timestamp. A replacement includes all candidates
/// still alive at the target, an incremental batch only the crossed interval.
final class DanmakuBatch<T> {
  const DanmakuBatch({
    required this.positionMs,
    required this.rate,
    required this.replace,
    required this.cues,
  });
  final int positionMs;
  final double rate;
  final bool replace;
  final Iterable<TimedDanmaku<T>> cues;
}

/// The same collision test applies to live arrivals and time-addressed cues.
/// A wider follower must not overtake the previous line before it exits.
bool canFollow({
  required double screen,
  required double previousX,
  required double previousWidth,
  required double width,
  required bool fixedVelocity,
}) {
  final right = previousX + previousWidth;
  if (right > screen) return false;
  return fixedVelocity ||
      previousWidth >= width ||
      right * width <= screen * (screen - previousX);
}

final class Placement {
  const Placement(this.track, this.scrolling, this.size);
  final int track;
  final bool scrolling;
  final Size size;
}

typedef _Lead = ({int startMs, double width, bool reverse});

/// Keep only measurements and lane choices. Rendered images belong exclusively
/// to the active canvas, including while scrubbing over a dense segment.
final class DanmakuPaths {
  DanmakuPaths({
    required this.screen,
    required this.tracks,
    required this.options,
    required double rate,
  }) : scrollMs = options.durationInMilliseconds * rate,
       staticMs = options.staticDurationInMilliseconds * rate,
       _scroll = List.filled(tracks, null),
       _fixed = List.filled(tracks, 0);

  final double screen;
  final int tracks;
  final DanmakuOption options;
  final double scrollMs;
  final double staticMs;
  final List<_Lead?> _scroll;
  final List<int> _fixed;
  static const _maxHistory = 8192;
  final _history = <Object, Placement>{};

  void rewind() {
    _scroll.fillRange(0, tracks, null);
    _fixed.fillRange(0, tracks, 0);
  }

  double xAt(double width, int ageMs) =>
      screen -
      (options.scrollFixedVelocity ? screen : screen + width) *
          ageMs /
          scrollMs;

  bool _fits(int track, int startMs, double width, bool reverse) {
    final lead = _scroll[track];
    if (lead == null) return true;
    if (lead.reverse != reverse) {
      return xAt(lead.width, startMs - lead.startMs) <= -lead.width;
    }
    return canFollow(
      screen: screen,
      previousX: xAt(lead.width, startMs - lead.startMs),
      previousWidth: lead.width,
      width: width,
      fixedVelocity: options.scrollFixedVelocity,
    );
  }

  Placement? place<T>(TimedDanmaku<T> cue, Size Function() measure) {
    final (:key, :startMs, :content) = cue;
    if (tracks == 0 || screen <= 0 || options.hideWhat(content.type)) {
      return null;
    }
    final known = _history[key];
    if (known != null && known.track < 0) return null;
    final size = known?.size ?? measure();
    final bottom = content.type == DanmakuItemType.bottom;
    final pinned = bottom || content.type == DanmakuItemType.top;
    Placement? chosen;
    // Prefer a previously seen route even when a now-expired predecessor
    // fell outside the reconstructed window. Late arrivals still reserve lanes.
    if (known != null && known.track >= 0) {
      final free = known.scrolling
          ? options.massiveMode ||
                content.selfSend ||
                _fits(known.track, startMs, size.width, content.reverse)
          : _fixed[known.track] <= startMs;
      if (free) chosen = known;
    }
    if (chosen == null &&
        pinned &&
        !(options.static2Scroll && size.width > screen)) {
      for (var i = 0; i < tracks; i++) {
        final lane = bottom ? tracks - 1 - i : i;
        if (_fixed[lane] <= startMs) {
          chosen = Placement(lane, false, size);
          break;
        }
      }
    }
    if (chosen == null &&
        (!pinned || options.static2Scroll && !options.hideScroll)) {
      for (var i = 0; i < tracks; i++) {
        final lane = bottom ? tracks - 1 - i : i;
        if (_fits(lane, startMs, size.width, content.reverse)) {
          chosen = Placement(lane, true, size);
          break;
        }
      }
      if (chosen == null && options.massiveMode) {
        chosen = Placement(
          content.selfSend ? 0 : key.hashCode % tracks,
          true,
          size,
        );
      }
    }
    if (chosen == null && content.selfSend) chosen = Placement(0, true, size);
    if (chosen != null) {
      if (chosen.scrolling) {
        _scroll[chosen.track] = (
          startMs: startMs,
          width: size.width,
          reverse: content.reverse,
        );
      } else {
        _fixed[chosen.track] = startMs + math.max(1, staticMs.ceil());
      }
    }
    if (known == null && _history.length >= _maxHistory) {
      _history.remove(_history.keys.first);
    }
    _history[key] = chosen ?? Placement(-1, false, size);
    return chosen;
  }
}
