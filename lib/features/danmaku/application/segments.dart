import 'package:pilinarafuture/domain/in_flight.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/danmaku/application/submissions.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/observability/report.dart';

typedef SegmentResult = LoadingState<DmSegMobileReply>;
typedef SegmentRead = Future<SegmentResult> Function(int cid, int index);
typedef _Key = (int cid, int index);

/// A decoder's original, unmerged segments. Keep in-flight work separate
/// from the bounded replay cache. A long density scan may share a request
/// with playback, but it may not evict playback's working set.
final class DanmakuSegments {
  DanmakuSegments({
    required this.fetch,
    required this.revision,
    required this.collect,
    this.capacity = 6,
    this.onLookup,
  }) : assert(capacity > 0);

  final SegmentRead fetch;
  final int Function() revision;
  final void Function(int cid, List<DanmakuElem> records) collect;
  final int capacity;
  final void Function(CacheAccess)? onLookup;
  final _pending = InFlight<_Key, SegmentResult>();
  final _recent = <_Key, SegmentResult>{};
  final _retain = <_Key>{};
  final _submissions = <int, DanmakuSubmissions>{};
  DanmakuSubmissions? submissions(int cid, {bool create = false}) {
    if (_closed) return null;
    _syncOwner(revision());
    if (!create) return _submissions[cid];
    return _submissions.putIfAbsent(cid, () {
      if (_submissions.length == capacity) {
        _submissions.remove(_submissions.keys.first);
      }
      return DanmakuSubmissions();
    });
  }

  int? _owner;
  bool _closed = false;

  void _syncOwner(int owner) {
    if (_owner == owner) return;
    _owner = owner;
    _pending.clear();
    _recent.clear();
    _submissions.clear();
    _retain.clear();
  }

  static const _cancelled = Failure(null, kind: FailureKind.cancelled);
  Future<SegmentResult> read(int cid, int index, {bool retain = true}) {
    if (_closed) return Future.value(_cancelled);
    final owner = revision();
    _syncOwner(owner);
    final key = (cid, index);
    final cached = _recent.remove(key);
    if (cached != null) {
      onLookup?.call(.hit);
      _recent[key] = cached;
      return Future.value(cached);
    }
    onLookup?.call(_pending.contains(key) ? .shared : .miss);
    if (retain) _retain.add(key);
    return _pending.run(key, () async {
      SegmentResult result;
      try {
        result = await fetch(cid, index);
      } catch (_) {
        result = const Failure(null, kind: FailureKind.network);
      }
      if (_closed || owner != revision()) return _cancelled;
      final keep = _retain.remove(key);
      if (result case Success(:final response)) {
        if (keep) {
          if (_recent.length >= capacity) _recent.remove(_recent.keys.first);
          _recent[key] = result;
        }
        collect(cid, response.elems);
      }
      return result;
    });
  }

  /// In-flight reads perform their own collection on completion.
  void collectCached(int cid) {
    if (_closed) return;
    _syncOwner(revision());
    for (final entry in _recent.entries.toList(growable: false)) {
      if (entry.key.$1 == cid) collect(cid, entry.value.data.elems);
    }
  }

  void close() {
    _closed = true;
    _pending.clear();
    _recent.clear();
    _submissions.clear();
    _retain.clear();
  }
}
