/// The engine publishes positions, not every tenth of a second. Deliver
/// crossed buckets once during continuous playback, but never replay the gap
/// on an explicit seek, loop, suspension or source change.
final class DanmakuPlayhead<T> {
  static const stepMs = 100;
  static int tickOf(int ms) => ms <= 0 ? 0 : ms ~/ stepMs;

  final _items = <int, List<T>>{};
  List<T>? at(int tick) => _items[tick];
  void add(int ms, T item) => (_items[tickOf(ms)] ??= []).add(item);
  void clear() {
    _items.clear();
    reset();
  }

  List<T>? read(({int first, int last}) range) {
    if (range.first == range.last) return at(range.last);
    List<T>? result;
    for (var i = range.first; i <= range.last; i++) {
      final bucket = at(i);
      if (bucket != null) (result ??= []).addAll(bucket);
    }
    return result;
  }

  int? _previous;
  int? _revision;

  ({int first, int last})? advance(
    int ms, {
    required int revision,
    required double rate,
  }) {
    final tick = tickOf(ms);
    final previous = _revision == revision ? _previous : null;
    if (previous == tick) return null;
    _previous = tick;
    _revision = revision;
    // Allow half a second of callback jitter, in playback time. Bound catch-up
    // even for very fast rates to avoid flooding the canvas on wake-up.
    final budget = (rate.isFinite && rate > 1)
        ? (rate.clamp(1.0, 3.0) * 5).ceil()
        : 5;
    final continuous =
        previous != null && tick > previous && tick - previous <= budget;
    return (first: continuous ? previous + 1 : tick, last: tick);
  }

  void reset() {
    _previous = null;
  }
}
