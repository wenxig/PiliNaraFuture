import 'dart:async';

import 'package:pilinarafuture/domain/danmaku/metadata.dart';

typedef LikeStats = Map<int, ({bool liked, int count})>;

/// Scan one ten-second window every five seconds. A seek replaces any queued
/// window; only one request can be pending per layer. Read a batch lazily so
/// a dense segment never allocates metadata for an entire skipped window.
final class DanmakuLikeWindow {
  DanmakuLikeWindow({
    required this.viewer,
    required this.itemsAt,
    required this.fetch,
    required this.onError,
  });
  final int? Function() viewer;
  final Iterable<VideoDanmaku> Function(int) itemsAt;
  final Future<LikeStats> Function(Iterable<int>) fetch;
  final void Function(Object, StackTrace) onError;
  (int, int)? _window;
  (int, int)? _queued;
  bool _closed = false;
  bool _running = false;

  void invalidate() => _window = null;

  void move(int tick) {
    if (_closed) return;
    final owner = viewer();
    if (owner == null) {
      _queued = null;
      _window = null;
      return;
    }
    final key = (owner, tick ~/ 50);
    if (_window == key) return;
    _window = key;
    _queued = (owner, tick);
    if (!_running) unawaited(_drain());
  }

  Future<void> _drain() async {
    _running = true;
    try {
      while (!_closed && _queued != null) {
        final (owner, tick) = _queued!;
        _queued = null;
        if (owner != viewer()) continue;
        try {
          await _load(owner, tick);
        } catch (error, trace) {
          if (!_closed && viewer() == owner) onError(error, trace);
        }
      }
    } finally {
      _running = false;
    }
  }

  Future<void> _load(int owner, int tick) async {
    final seen = <int>{};
    final batch = <VideoDanmaku>[];
    for (var i = tick; i < tick + 100; i++) {
      for (final item in itemsAt(i)) {
        if (item.id <= 0 || item.hasLikeStats || !seen.add(item.id)) continue;
        batch.add(item);
        if (batch.length == 50) {
          await _request(owner, batch);
          if (_closed || _queued != null || owner != viewer()) return;
          batch.clear();
        }
      }
    }
    if (batch.isNotEmpty) await _request(owner, batch);
  }

  Future<void> _request(int owner, List<VideoDanmaku> items) async {
    final result = await fetch([for (final item in items) item.id]);
    if (_closed || owner != viewer()) return;
    for (final item in items) {
      final stats = result[item.id];
      if (stats != null && !item.hasLikeStats) {
        item.setLike(stats.liked, stats.count);
      }
    }
  }

  void close() {
    _closed = true;
    _window = null;
    _queued = null;
  }
}
