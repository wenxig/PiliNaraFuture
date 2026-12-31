import 'package:pilinarafuture/domain/loading_state.dart';

enum VisibilityEvidence {
  listed,
  direct,
  signedOnly,
  missing,
  inconclusive,
  cancelled,
}

typedef ThreadSample = ({int? root, List<int> ids, bool last});

/// Evidence comes from the same existing anonymous and authenticated views.
/// A timeout, malformed page or repeating cursor cannot establish visibility.
final class ReplyVisibility {
  const ReplyVisibility({
    required this._current,
    required this._listed,
    required this._thread,
  });
  final bool Function() _current;
  final Future<LoadingState<bool>> Function() _listed;
  final Future<LoadingState<ThreadSample>> Function(
    int root,
    int page,
    bool signedIn,
  )
  _thread;

  Future<VisibilityEvidence> check({required int root, required int id}) async {
    if (!_current()) return .cancelled;
    if (id <= 0 || root < 0) return .inconclusive;
    if (root == 0) return _root(id);
    final public = await _scan(root, id, false);
    if (public != .missing) return public;
    return _scan(root, id, true);
  }

  Future<VisibilityEvidence> _root(int id) async {
    final recent = await _listed();
    if (!_current()) return .cancelled;
    if (!recent.isSuccess) return .inconclusive;
    if (recent.data) return .listed;
    final own = await _thread(id, 1, true);
    if (!_current()) return .cancelled;
    if (own case Failure(kind: FailureKind.business, code: 12022)) {
      return .missing;
    }
    if (!own.isSuccess) return .inconclusive;
    final public = await _thread(id, 1, false);
    if (!_current()) return .cancelled;
    if (public.dataOrNull?.root == id) return .direct;
    if (own.data.root == id &&
        public is Failure &&
        public.kind == FailureKind.business &&
        public.code == 12022) {
      return .signedOnly;
    }
    return .inconclusive;
  }

  Future<VisibilityEvidence> _scan(int root, int id, bool signedIn) async {
    final visited = <int>{};
    for (var page = 1; ; page++) {
      if (!_current()) return .cancelled;
      final response = await _thread(root, page, signedIn);
      if (!_current()) return .cancelled;
      if (response case Failure(kind: FailureKind.business, code: 12022)) {
        return .missing;
      }
      if (!response.isSuccess) return .inconclusive;
      final sample = response.data;
      if (sample.root != null && sample.root != root) return .inconclusive;
      if (sample.ids.contains(id)) return signedIn ? .signedOnly : .listed;
      if (sample.ids.isEmpty) return .missing;
      final before = visited.length;
      visited.addAll(sample.ids);
      if (visited.length == before) return .inconclusive;
      if (sample.last) return .missing;
    }
  }
}
