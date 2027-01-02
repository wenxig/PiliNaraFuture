import 'dart:math' as math;

import 'package:canvas_danmaku/canvas_danmaku.dart';

import 'package:pilinarafuture/features/danmaku/rendering/special.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';

typedef LabelStyle = ({String text, int color, double scale, bool colorful});

final class DanmakuCue {
  DanmakuCue(
    this.id,
    this.progress,
    this.mode,
    this.style,
    this.special,
    this.duration,
  );
  final String id;
  final int progress, mode, duration;
  final LabelStyle style;
  final SpecialDanmakuContentItem<void>? special;
  late final int lane = id.hashCode & 0x7fffffff;
  int get end => progress + duration;
}

/// A window is replaced atomically. Between entries and expirations the draw
/// order is unchanged, so the painter can reuse its buffers across frames.
final class CueTimeline {
  CueTimeline(this.options);
  final DanmakuOption options;
  final active = <DanmakuCue>[];
  List<DanmakuCue> _items = [];
  int _cursor = 0, _ahead = 0, _longest = 0;
  int? _last, _expiry;
  // The latest end of a cue already removed, or a conservative upper
  // bound for the prefix skipped by the last binary search.
  int? _pastEnd;

  Iterable<LabelStyle> get styles => _items.map((e) => e.style);

  void replace(Iterable<DanmakuElem> records) {
    final unique = <String, DanmakuCue>{};
    for (final e in records) {
      final id = danmakuId(e);
      if (id.isEmpty || unique.containsKey(id) || e.mode < 1 || e.mode > 7) {
        continue;
      }
      SpecialDanmakuContentItem<void>? special;
      if (e.mode == 7) {
        special = decodeSpecial<void>(e);
        if (special == null) continue;
      }
      unique[id] = DanmakuCue(
        id,
        e.progress,
        e.mode,
        (
          text: special?.text ?? e.content,
          color: e.color,
          scale: special == null && e.fontsize == smallDanmakuFontSize
              ? options.smallFontScale
              : e.fontsize > 0
              ? e.fontsize / 25
              : 1.0,
          colorful: e.colorful == DmColorfulType.VipGradualColor,
        ),
        special,
        special?.duration ??
            ((e.mode == 4 || e.mode == 5)
                    ? options.staticDurationInMilliseconds
                    : options.durationInMilliseconds)
                .round(),
      );
    }
    _items = unique.values.toList(growable: false)
      ..sort((a, b) {
        final t = a.progress.compareTo(b.progress);
        return t == 0 ? a.id.compareTo(b.id) : t;
      });
    _longest = _items.fold(0, (n, c) => math.max(n, c.duration));
    _last = _expiry = _pastEnd = null;
    _cursor = _ahead = 0;
    active.clear();
  }

  int _lowerBound(int ms) {
    var lo = 0, hi = _items.length;
    while (lo < hi) {
      final mid = (lo + hi) >>> 1;
      if (_items[mid].progress < ms) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  bool advance(int ms, {bool retainLookahead = false}) {
    final last = _last;
    // A draw plan stores motion as a function of media time. Reuse it
    // backwards too, until a start or end boundary is crossed. Starts are
    // sorted, but a short fixed cue may have ended after a later one began.
    if (last != null &&
        ms < last &&
        (_cursor == 0 || ms >= _items[_cursor - 1].progress) &&
        (_pastEnd == null || ms >= _pastEnd!)) {
      _last = ms;
      if (!retainLookahead) _ahead = _cursor;
      return false;
    }
    var changed = false;
    if (last == null || ms < last || ms - last > 1000) {
      _cursor = _lowerBound(ms - _longest);
      _pastEnd = _cursor == 0 ? null : _items[_cursor - 1].progress + _longest;
      // Preserve a partially prepared future window on clock corrections.
      if (!retainLookahead) _ahead = _cursor;
      _expiry = null;
      active.clear();
      changed = true;
    } else if (_expiry != null && ms >= _expiry!) {
      _expiry = null;
      active.removeWhere((cue) {
        if (ms >= cue.end) {
          _expired(cue.end);
          return true;
        }
        _expiresAt(cue.end);
        return false;
      });
      changed = true;
    }
    _last = ms;
    while (_cursor < _items.length && _items[_cursor].progress <= ms) {
      final cue = _items[_cursor++];
      if (ms < cue.end) {
        _expiresAt(cue.end);
        active.add(cue);
        changed = true;
      } else {
        _expired(cue.end);
      }
    }
    _ahead = math.max(_cursor, _ahead);
    return changed;
  }

  void _expired(int end) {
    if (_pastEnd == null || end > _pastEnd!) _pastEnd = end;
  }

  void _expiresAt(int end) {
    if (_expiry == null || end < _expiry!) _expiry = end;
  }

  /// An interrupted queue may have claimed later entries without submitting
  /// their textures. Start at the first cue that has not appeared yet.
  void revisitUpcoming() => _ahead = _cursor;

  DanmakuCue? get queueHead =>
      _ahead == _cursor && _cursor < _items.length ? _items[_cursor] : null;

  Iterable<LabelStyle> upcomingStyles(int horizon) sync* {
    for (var i = _cursor; i < _items.length; i++) {
      final cue = _items[i];
      if (cue.progress > horizon) break;
      if (cue.special == null) yield cue.style;
    }
  }

  bool hasUpcoming(int horizon) =>
      _ahead < _items.length && _items[_ahead].progress <= horizon;

  /// A dense window merits a larger share of the frame. Only inspect the
  /// endpoints, including for large windows with thousands of simultaneous IDs.
  bool hasBurst(int horizon) =>
      _ahead + 127 < _items.length && _items[_ahead + 127].progress <= horizon;

  /// Consume each look-ahead entry once, including when many share a timestamp.
  DanmakuCue? nextBefore(int horizon) =>
      hasUpcoming(horizon) ? _items[_ahead++] : null;
}
