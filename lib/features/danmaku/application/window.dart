import 'dart:async';
import 'dart:math';

import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/features/danmaku/application/segments.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/segment.dart';

typedef _Bounds = ({int from, int to});

/// Keep one complete look-ahead bucket and enough history to finish every
/// regular scrolling and fixed cue. SQL includes longer special cues whose
/// end time overlaps the interval. Seeking cancels publication and retries.
final class DanmakuWindow {
  DanmakuWindow({
    required this.cid,
    required this.archive,
    required this.durationMs,
    required this.segment,
    required this.onChange,
    required this.onError,
    this.file,
  });

  final int cid;
  final Future<List<DanmakuElem>> Function(int, int) archive;
  final int Function() durationMs;
  final SegmentRead segment;
  final Future<List<DanmakuElem>> Function()? file;
  final void Function(Iterable<DanmakuElem>) onChange;
  final void Function(Object, StackTrace) onError;
  static const _bucketMs = 30000;

  final _intent = LatestIntent();
  _Bounds? _bounds;
  int _lookBack = _bucketMs;
  int _bucket = -1;
  bool _closed = false;
  bool _reading = false;
  bool _dirty = false;
  Timer? _retry;
  Timer? _archiveRetry;
  List<DanmakuElem> _local = const [], _online = const [];
  Future<List<DanmakuElem>>? _fileItems;
  Iterable<DanmakuElem> get items => _local.followedBy(_online);

  /// A pointer preview must never advance network or database reads.
  bool contains(int ms) {
    final bounds = _bounds;
    return bounds != null && ms >= bounds.from && ms < bounds.to;
  }

  void move(int ms, {required int lifetimeMs}) {
    if (_closed) return;
    final bucket = max(0, ms ~/ _bucketMs);
    final back = max(_bucketMs, lifetimeMs);
    if (_bucket == bucket && _lookBack == back) return;
    _bucket = bucket;
    _lookBack = back;
    final bounds = (
      from: max(0, bucket * _bucketMs - back),
      to: (bucket + 2) * _bucketMs,
    );
    if (_bounds == bounds) return;
    _bounds = bounds;
    _retry?.cancel();
    refreshArchive();
    unawaited(_load(bounds, _intent.begin()));
  }

  /// Combine a burst of writes and seeks into at most one running read and
  /// one latest read. Old results never replace the new bucket.
  void refreshArchive() {
    if (_closed || _bounds == null) return;
    _archiveRetry?.cancel();
    _dirty = true;
    if (!_reading) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    _reading = true;
    try {
      while (_dirty && !_closed) {
        _dirty = false;
        final bounds = _bounds!;
        try {
          final local = await archive(bounds.from, bounds.to);
          if (_closed || _dirty) continue;
          if (local.isEmpty && _local.isEmpty) continue;
          _local = local;
          onChange(items);
        } catch (error, trace) {
          if (_closed || _dirty) continue;
          onError(error, trace);
          _archiveRetry = Timer(const Duration(seconds: 10), refreshArchive);
        }
      }
    } finally {
      _reading = false;
    }
  }

  Future<void> _load(_Bounds bounds, bool Function() current) async {
    bool inside(DanmakuElem e) =>
        (e.progress >= bounds.from || e.mode == 7) && e.progress < bounds.to;
    var retry = false;
    try {
      Iterable<DanmakuElem> records;
      if (file case final read?) {
        records = await (_fileItems ??= read());
      } else {
        final duration = durationMs();
        final end = duration > 0 ? min(duration, bounds.to) : bounds.to;
        final from = DanmakuSegment.indexAt(bounds.from);
        final count = DanmakuSegment.count(end);
        final results = await Future.wait([
          for (var i = from; i < count; i++) segment(cid, i),
        ]);
        if (!current()) return;
        final failed = <int>{
          for (var i = 0; i < results.length; i++)
            if (!results[i].isSuccess) from + i,
        };
        retry = failed.isNotEmpty;
        records = results.expand(
          (r) => r.dataOrNull?.elems ?? const <DanmakuElem>[],
        );
        if (retry) {
          records = records.followedBy(
            _online.where(
              (e) => failed.contains(DanmakuSegment.indexAt(e.progress)),
            ),
          );
        }
      }
      if (!current()) return;
      final next = records.where(inside).toList(growable: false);
      if (next.isNotEmpty || _online.isNotEmpty) {
        _online = next;
        onChange(items);
      }
    } catch (error, trace) {
      if (!current()) return;
      _fileItems = null;
      retry = true;
      onError(error, trace);
    }
    if (retry && current()) {
      _retry = Timer(const Duration(seconds: 10), () => _load(bounds, current));
    }
  }

  void close() {
    _closed = true;
    _intent.cancel();
    _retry?.cancel();
    _archiveRetry?.cancel();
    _fileItems = null;
    _local = const [];
    _online = const [];
  }
}
