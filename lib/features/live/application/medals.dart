import 'package:synchronized/synchronized.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef MedalChange = ({int revision, int? id});

/// The room, composer and management page share one wearing choice per login.
/// Manual choices supersede stale room lookups, including work queued behind a write.
final class MedalSession {
  MedalSession({
    required this._current,
    required this._wear,
  });

  final bool Function() _current;
  final Future<LoadingState<void>> Function(int?) _wear;
  final _writes = Lock();
  final _changes = signal<MedalChange?>(null);
  ReadonlySignal<MedalChange?> get changes => _changes;
  int _revision = 0;
  int get revision => _revision;
  bool get current => _current();

  static const _cancelled = Failure(null, kind: FailureKind.cancelled);
  Future<LoadingState<void>> choose(
    int? id, {
    int? automaticAt,
    bool Function()? active,
  }) async {
    bool valid() => current && (active?.call() ?? true);
    if (!valid() || (automaticAt != null && automaticAt != revision)) {
      return _cancelled;
    }
    final intent = ++_revision;
    return _writes.synchronized(() async {
      if (!valid() || intent != _revision) return _cancelled;
      final response = await _wear(id);
      if (!current) return _cancelled;
      if (response.isSuccess) _changes.value = (revision: intent, id: id);
      return intent == _revision && valid() ? response : _cancelled;
    });
  }
}
