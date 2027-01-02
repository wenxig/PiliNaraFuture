import 'dart:math';

typedef DanmakuRange = ({int startMs, int endMs, bool replace});

/// The index is coarse for fast lookups, but release and rewind are both
/// precise to the media timestamp. A bucket may arrive out of order when a
/// neighbouring segment completes a merge.
final class DanmakuPlayhead<T> {
  DanmakuPlayhead(this._timeOf);
  final int Function(T) _timeOf;
  static const stepMs = 100;
  static int tickOf(int ms) => ms <= 0 ? 0 : ms ~/ stepMs;
  final _items = <int, List<T>>{};
  final _extended = <({T item, int endMs})>[];
  int? _previous;
  int? get position => _previous;
  List<T>? at(int tick) => _items[tick];

  void add(T item, {int? endMs}) {
    final ms = _timeOf(item);
    final bucket = (_items[tickOf(ms)] ??= []);
    var index = bucket.length;
    while (index > 0 && _timeOf(bucket[index - 1]) > ms) {
      index--;
    }
    bucket.insert(index, item);
    if (endMs != null) {
      var index = _extended.length;
      while (index > 0 && _timeOf(_extended[index - 1].item) > ms) {
        index--;
      }
      _extended.insert(index, (item: item, endMs: endMs));
    }
  }

  /// A normal update covers (previous, now]. Explicit seeks, loops and long
  /// interruptions rebuild the visible tail instead of replaying the gap.
  DanmakuRange? advance(
    int ms, {
    required int lookBackMs,
    required double rate,
    bool replace = false,
  }) {
    ms = max(0, ms);
    final previous = _previous;
    if (!replace && previous == ms) return null;
    _previous = ms;
    final budget = rate.isFinite ? (rate.clamp(1.0, 3.0) * 500).ceil() : 500;
    if (!replace &&
        previous != null &&
        ms > previous &&
        ms - previous <= budget) {
      return (startMs: previous + 1, endMs: ms, replace: false);
    }
    return (startMs: max(0, ms - lookBackMs), endMs: ms, replace: true);
  }

  Iterable<T> read(DanmakuRange range) sync* {
    if (range.replace) {
      for (final cue in _extended) {
        if (_timeOf(cue.item) >= range.startMs) break;
        if (cue.endMs > range.endMs) yield cue.item;
      }
    }
    final last = tickOf(range.endMs);
    for (var i = tickOf(range.startMs); i <= last; i++) {
      final bucket = _items[i];
      if (bucket == null) continue;
      for (final item in bucket) {
        final ms = _timeOf(item);
        if (ms > range.endMs) break;
        if (ms >= range.startMs) yield item;
      }
    }
  }

  void reset() => _previous = null;
  void clear() {
    _items.clear();
    _extended.clear();
    reset();
  }
}
