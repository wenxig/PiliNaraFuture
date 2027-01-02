import 'dart:async';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/observability/performance.dart';

typedef ReadPreview = Future<LoadingState<VideoReplyPreview?>> Function(
  int aid,
  CancelToken token,
);

/// Keep only a few recent sets of first-row previews in this search panel.
/// The empty result of a successful read is cacheable. Failures are not.
final class SearchPreviews {
  SearchPreviews({
    this.capacity = 12,
    required this._read,
    void Function(CacheAccess)? record,
  }) : _record = record ?? _observe {
    if (capacity < 1) throw ArgumentError.value(capacity, 'capacity');
  }

  final int capacity;
  final ReadPreview _read;
  final void Function(CacheAccess) _record;
  final _entries = <int, _PreviewRead>{};
  bool _closed = false;
  static void _observe(CacheAccess access) =>
      appPerformance.recordCache(.searchPreview, access);

  Future<VideoReplyPreview?> forVideo(int aid) {
    if (_closed || aid <= 0) return Future.value();
    final known = _entries.remove(aid);
    if (known != null) {
      _entries[aid] = known;
      _record(known.result.isCompleted ? .hit : .shared);
      return known.result.future;
    }
    _record(.miss);
    if (_entries.length == capacity) {
      _entries.remove(_entries.keys.first)!.cancel();
    }
    final entry = _entries[aid] = _PreviewRead();
    unawaited(_load(aid, entry));
    return entry.result.future;
  }

  Future<void> _load(int aid, _PreviewRead entry) async {
    try {
      final result = await _read(aid, entry.token);
      if (result case Success(:final response) when !entry.result.isCompleted) {
        entry.result.complete(response);
        return;
      }
    } catch (_) {
      // A preview is optional. Never write comment content into the logs.
    }
    if (identical(_entries[aid], entry)) _entries.remove(aid);
    if (!entry.result.isCompleted) entry.result.complete();
  }

  void clear() {
    final reads = _entries.values.toList(growable: false);
    _entries.clear();
    for (final entry in reads) {
      entry.cancel();
    }
  }

  void close() {
    _closed = true;
    clear();
  }
}

final class _PreviewRead {
  final token = CancelToken();
  final result = Completer<VideoReplyPreview?>();
  void cancel() {
    if (result.isCompleted) return;
    result.complete();
    token.cancel();
  }
}
