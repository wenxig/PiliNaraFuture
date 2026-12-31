import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/relation/data.dart';

enum RelationChange {
  follow,
  unfollow,
  block,
  unblock,
  removeFan,
  addSpecial,
  removeSpecial,
}

abstract interface class RelationshipSource {
  bool get current;
  Future<LoadingState<RelationData>> fetch(int mid);
  Future<LoadingState<void>> change(int mid, RelationChange change);
  Future<LoadingState<void>> setGroups(int mid, List<int> groups);
}

/// One instance per login. Independent creators can be updated in parallel.
/// Commands never join each other, even when the requested states coincide:
/// only the initiating view may acknowledge the mutation.
final class Relationships {
  Relationships(this._source);
  final RelationshipSource _source;
  final _reads = InFlight<int, LoadingState<RelationData>>();
  final _versions = <int, Object>{};
  final _writing = <int>{};
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);

  bool get current => _source.current;
  bool canChange(int mid) => current && !_writing.contains(mid);

  Future<LoadingState<RelationData>> read(int mid) {
    if (!canChange(mid)) return Future.value(_cancelled);
    return _reads.run(mid, () async {
      final token = _versions[mid] = Object();
      try {
        final result = await _source.fetch(mid);
        return current && identical(_versions[mid], token)
            ? result
            : _cancelled;
      } finally {
        if (identical(_versions[mid], token)) _versions.remove(mid);
      }
    });
  }

  Future<LoadingState<void>> change(int mid, RelationChange change) =>
      _write(mid, () => _source.change(mid, change));

  Future<LoadingState<void>> setGroups(int mid, Iterable<int> groups) {
    final selected = List<int>.unmodifiable(
      groups.where((id) => id != 0).toSet(),
    );
    return _write(mid, () => _source.setGroups(mid, selected));
  }

  Future<LoadingState<void>> _write(
    int mid,
    Future<LoadingState<void>> Function() command,
  ) async {
    if (!current || !_writing.add(mid)) return _cancelled;
    _versions.remove(mid);
    _reads.forget(mid);
    try {
      final result = await command();
      return current ? result : _cancelled;
    } finally {
      _writing.remove(mid);
    }
  }
}

extension FollowSnapshot on RelationData {
  int get displayAttribute => special == 1 ? -10 : attribute ?? 0;
  bool get followed => !const {0, 128, -1}.contains(displayAttribute);

  RelationData withGroups(Iterable<int> ids) {
    final groups = List<int>.unmodifiable(ids.where((id) => id != 0).toSet());
    return RelationData(
      attribute: attribute == 4 ? 4 : 2,
      mtime: mtime,
      special: groups.contains(-10) ? 1 : 0,
      tag: groups,
    );
  }
}
