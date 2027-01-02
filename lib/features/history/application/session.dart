import 'dart:async';

import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/state/signals.dart';

String? historyKey(HistoryItemModel row) {
  final business = row.history.business;
  final kid = row.kid;
  if (business == null || business.isEmpty || kid == null) return null;
  return '${business}_$kid';
}

/// One login instance owns its status and broadcasts successful changes to
/// every mounted copy of history and history search. No entries are retained.
final class HistorySession {
  HistorySession({
    required bool initial,
    required this._current,
    required this._read,
    required this._pause,
    required this._persist,
    required this._erase,
    required this._remove,
  }) : _paused = signal(initial);

  final bool Function() _current;
  final Future<LoadingState<bool>> Function() _read;
  final Future<LoadingState<void>> Function(bool) _pause;
  final Future<void> Function(bool) _persist;
  final Future<LoadingState<void>> Function() _erase;
  final Future<LoadingState<void>> Function(String keys) _remove;
  final Signal<bool> _paused;
  ReadonlySignal<bool> get paused => _paused;
  final _deletions = StreamController<Set<String>?>.broadcast(sync: true);

  /// A null payload represents clearing every entry.
  Stream<Set<String>?> get deletions => _deletions.stream;
  final _reads = InFlight<int, LoadingState<bool>>();
  final _changes = InFlight<bool, LoadingState<void>>();
  final _removals = InFlight<String, LoadingState<void>>();
  int _revision = 0;
  bool _updating = false;
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);

  Future<LoadingState<bool>> synchronize() {
    final revision = _revision;
    if (!_current() || _updating) return Future.value(_cancelled);
    return _reads.run(revision, () async {
      final result = await _read();
      if (revision != _revision || !_current()) return _cancelled;
      if (result case Success(:final response)) {
        _paused.value = response;
        await _persist(response);
      }
      return result;
    });
  }

  Future<LoadingState<void>> setPaused(bool value) =>
      _changes.run(value, () async {
        if (!_current() || _updating) return _cancelled;
        _updating = true;
        try {
          final result = await _pause(value);
          if (!_current()) return _cancelled;
          if (result.isSuccess) {
            _revision++;
            _paused.value = value;
            await _persist(value);
          }
          return result;
        } finally {
          _updating = false;
        }
      });

  Future<LoadingState<void>> clear() => _mutate(null);
  Future<LoadingState<void>> delete(Iterable<HistoryItemModel> entries) {
    final keys = entries.map(historyKey).nonNulls.toSet();
    if (keys.isEmpty) return Future.value(_cancelled);
    return _mutate(Set.unmodifiable(keys));
  }

  Future<LoadingState<void>> _mutate(Set<String>? keys) {
    final ids = keys?.join(',') ?? '';
    return _removals.run(ids, () async {
      if (!_current()) return _cancelled;
      final result = await (keys == null ? _erase() : _remove(ids));
      if (!_current()) return _cancelled;
      if (result.isSuccess) _deletions.add(keys);
      return result;
    });
  }
}
