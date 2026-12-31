import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:canvas_danmaku/canvas_danmaku.dart';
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
    this.path,
    this.duration,
  );
  final PathMetric? path;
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
  static final _motionPoints = RegExp(
    r'([ML])\s*(-?[0-9]+(?:\.[0-9]+)?)\s*,\s*(-?[0-9]+(?:\.[0-9]+)?)',
    caseSensitive: false,
  );
  List<DanmakuCue> _items = [];
  int _cursor = 0, _ahead = 0, _longest = 0;
  int? _last, _expiry;

  Iterable<LabelStyle> get styles => _items.map((e) => e.style);

  void replace(Iterable<DanmakuElem> records) {
    final unique = <String, DanmakuCue>{};
    for (final e in records) {
      final id = danmakuId(e);
      if (id.isEmpty || unique.containsKey(id) || e.mode < 1 || e.mode > 7) {
        continue;
      }
      SpecialDanmakuContentItem<void>? special;
      PathMetric? path;
      if (e.mode == 7) {
        try {
          final raw = jsonDecode(e.content) as List;
          if (raw.length < 5) continue;
          if (raw.length > 14 && raw[14] is String) {
            final points = _motionPoints.allMatches(raw[14] as String);
            final motion = Path();
            for (final point in points) {
              final x = double.parse(point[2]!) / 672,
                  y = double.parse(point[3]!) / 438;
              if (point[1]!.toUpperCase() == 'M') {
                motion.moveTo(x, y);
              } else {
                motion.lineTo(x, y);
              }
            }
            path = motion.computeMetrics().firstOrNull;
          }
          final args = [
            ...raw,
            ...List<dynamic>.filled(math.max(0, 14 - raw.length), null),
          ];
          special = SpecialDanmakuContentItem.fromList(
            Color(0xff000000 | e.color),
            e.fontsize.toDouble(),
            args,
            videoX: 672,
            videoY: 438,
          );
        } catch (_) {
          continue;
        }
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
        path,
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
    _last = _expiry = null;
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

  bool advance(int ms) {
    final last = _last;
    var changed = false;
    if (last == null || ms < last || ms - last > 1000) {
      _cursor = _ahead = _lowerBound(ms - _longest);
      _expiry = null;
      active.clear();
      changed = true;
    } else if (_expiry != null && ms >= _expiry!) {
      _expiry = null;
      active.removeWhere((cue) {
        if (ms >= cue.end) return true;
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
      }
    }
    _ahead = math.max(_cursor, _ahead);
    return changed;
  }

  void _expiresAt(int end) {
    if (_expiry == null || end < _expiry!) _expiry = end;
  }

  bool hasUpcoming(int horizon) =>
      _ahead < _items.length && _items[_ahead].progress <= horizon;

  /// Consume each look-ahead entry once, including when many share a timestamp.
  DanmakuCue? nextBefore(int horizon) =>
      hasUpcoming(horizon) ? _items[_ahead++] : null;
}
