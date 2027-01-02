import 'dart:async';
import 'dart:math';

import 'package:pilinarafuture/domain/media_range.dart';

/// The preview belongs to the panel, not the player. A later preview, closing
/// the editor or replacing the source invalidates every pending continuation.
final class SegmentPreview {
  SegmentPreview({
    required this._current,
    required this._positions,
    required this._seek,
    required this._playIfPaused,
  });

  final bool Function() _current;
  final Stream<Duration> _positions;
  final Future<void> Function(Duration) _seek;
  final Future<void> Function() _playIfPaused;

  Timer? _timer;
  StreamSubscription<Duration>? _reader;
  int _revision = 0;
  bool _closed = false;

  Future<void> play(MediaRange range) async {
    if (_closed || !_current()) return;
    _reset();
    final revision = _revision;
    bool active() => revision == _revision && _current();

    final start = (range.start * 1000).round();
    final end = Duration(milliseconds: (range.end * 1000).round());
    await _seek(
      start <= 0 ? end : Duration(milliseconds: max(0, start - 2000)),
    );
    if (!active()) return;
    await _playIfPaused();
    if (!active() || start <= 0) return;

    _timer = Timer(const Duration(seconds: 10), _reset);
    _reader = _positions.listen(
      (position) {
        if (revision != _revision) return;
        if (!_current()) {
          _reset();
        } else if (position.inMilliseconds >= start) {
          _reset();
          _seek(end);
        }
      },
      onDone: _reset,
      onError: (Object error) => _reset(),
      cancelOnError: true,
    );
  }

  void _reset() {
    _revision++;
    _timer?.cancel();
    _timer = null;
    _reader?.cancel();
    _reader = null;
  }

  void close() {
    _closed = true;
    _reset();
  }
}
