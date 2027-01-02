import 'dart:async';

import 'package:pilinarafuture/domain/elapsed.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/danmaku/application/segments.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';

/// Two active reads at most. When scrubbing, only the visible interval and
/// its adjacent tails can be waiting. A failed look-ahead must never
/// permanently hide the same segment once the viewer reaches it.
final class DanmakuScheduler {
  DanmakuScheduler({
    required this.read,
    required this.received,
    required this.missing,
    required this.onError,
    this.now = elapsedTime,
  });

  final Future<SegmentResult> Function(int) read;
  final Future<void> Function(int, DmSegMobileReply) received;
  final void Function(int) missing;
  final void Function(Object, StackTrace) onError;
  final Duration Function() now;

  final _loaded = <int>{};
  final _active = <int>{};
  final _backoff = <int, ({Duration until, int failures, bool ahead})>{};
  static const _limit = 5;
  int? _visible, _previous, _ahead;
  bool _closed = false;

  bool unavailable(int index) => (_backoff[index]?.failures ?? 0) >= _limit;

  bool loaded(int index) => _loaded.contains(index);

  void focus(int index, {bool prefetch = false, bool previous = false}) {
    if (_closed || index < 0) return;
    _visible = index;
    _previous = previous && index > 0 ? index - 1 : null;
    _ahead = prefetch ? index + 1 : null;
    _pump();
  }

  void _pump() {
    if (_closed) return;
    _start(_visible, ahead: false);
    _start(_previous, ahead: false);
    _start(_ahead, ahead: true);
  }

  void _start(int? index, {required bool ahead}) {
    if (index == null ||
        _active.length >= 2 ||
        _loaded.contains(index) ||
        _active.contains(index)) {
      return;
    }
    if (_backoff[index] case final wait?) {
      if (ahead && unavailable(index)) return;
      // The first real request has priority over a prefetch deadline.
      if ((ahead || !wait.ahead) && now() < wait.until) return;
    }
    _active.add(index);
    unawaited(_load(index, ahead));
  }

  Future<void> _load(int index, bool ahead) async {
    try {
      final result = await read(index);
      if (_closed) return;
      if (result case Success(:final response)) {
        await received(index, response);
        if (_closed) return;
        _backoff.remove(index);
        _loaded.add(index);
      } else {
        _delay(index, ahead);
      }
    } catch (error, trace) {
      if (!_closed) {
        _delay(index, ahead);
        onError(error, trace);
      }
    } finally {
      _active.remove(index);
      _pump();
    }
  }

  void _delay(int index, bool ahead) {
    final failures = (_backoff[index]?.failures ?? 0) + 1;
    final seconds = ahead ? 5 : failures.clamp(1, 5);
    _backoff[index] = (
      until: now() + Duration(seconds: seconds),
      failures: failures,
      ahead: ahead,
    );
    if (failures == _limit) missing(index);
  }

  void close() {
    _closed = true;
    _visible = _previous = null;
    _ahead = null;
    _backoff.clear();
    _loaded.clear();
    _active.clear();
  }
}
