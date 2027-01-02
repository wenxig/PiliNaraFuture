import 'package:pilinarafuture/domain/elapsed.dart';
import 'package:pilinarafuture/state/signals.dart';

/// One counter per indicator and per shell. A read may finish after a visit
/// to the inbox, a settings change or a new login. Only the latest can win.
final class BadgeCounter {
  BadgeCounter({
    required this._owner,
    required this._read,
    required this._interval,
    this._now = elapsedTime,
  });

  final Object? Function() _owner;
  final Future<int?> Function() _read;
  final Duration Function() _interval;
  final Duration Function() _now;
  int _revision = 0;
  Duration? _last;
  Object? _actor;
  final _count = signal(0);
  ReadonlySignal<int> get count => _count;

  Future<void> refresh({bool force = false}) async {
    final actor = _owner();
    if (actor == null) {
      clear();
      return;
    }
    if (!identical(actor, _actor)) clear();
    final now = _now();
    final last = _last;
    if (!force && last != null && now - last < _interval()) return;
    final revision = ++_revision;
    _last = now;
    final result = await _read();
    if (revision == _revision && identical(actor, _owner()) && result != null) {
      _count.value = result < 0 ? 0 : result;
    }
  }

  void clear({bool visited = false}) {
    _revision++;
    _actor = _owner();
    _last = visited ? _now() : null;
    _count.value = 0;
  }

  void close() {
    _revision++;
  }
}
