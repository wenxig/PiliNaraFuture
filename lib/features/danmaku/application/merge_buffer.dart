import 'dart:async';

import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/merge_output.dart';
import 'package:pilinarafuture/models/danmaku/segment.dart';

typedef MergePass = Future<DanmakuMergeSegmentOutput> Function(
  int index,
  List<DanmakuElem> current,
  List<DanmakuElem> next,
  int? cutoff,
);

final class _Part {
  _Part(this.pending);
  List<DanmakuElem>? pending;
  // Only a prefix can affect the previous segment. Keep it even if this
  // segment finishes first, then release it once that neighbour is final.
  List<DanmakuElem> prefix = const [];
  bool deferred = false;
  bool running = false;
}

/// Online: publish the head without waiting for the next six-minute segment.
/// Offline: partition a sparse file once, then merge only the playback window.
/// Neither path mutates the immutable originals shared with other players.
final class DanmakuMergeBuffer {
  DanmakuMergeBuffer({
    required this.windowMs,
    required this.merge,
    required this.terminal,
    required this.publish,
    required this.onError,
  });

  final int windowMs;
  final MergePass merge;
  final bool Function(int) terminal;
  final void Function(List<DanmakuElem>) publish;
  final void Function(Object, StackTrace) onError;
  final _parts = <int, _Part>{};
  bool _closed = false;
  int? _fileLast;
  int? get fileLast => _fileLast;

  bool _ready(int i) =>
      _fileLast != null || _parts.containsKey(i + 1) || terminal(i);

  Future<void> receive(int i, List<DanmakuElem> items) async {
    if (_closed || _parts.containsKey(i)) return;
    _parts[i] = _Part(items);
    if (i > 0) await process(i - 1);
    await process(i);
  }

  Future<void> loadFile(List<DanmakuElem> items, int positionMs) async {
    if (_closed || items.isEmpty || _fileLast != null) return;
    var last = 0;
    for (final item in items) {
      final i = DanmakuSegment.indexAt(item.progress);
      if (i > last) last = i;
      (_parts[i] ??= _Part([])).pending!.add(item);
    }
    _fileLast = last;
    await process(DanmakuSegment.indexAt(positionMs).clamp(0, last));
  }

  bool published(int index) =>
      _fileLast != null && _parts[index]?.pending == null;

  void focusFile(int index, {required bool prefetch, bool previous = false}) {
    if (_closed || _fileLast == null) return;
    for (final i in [
      index,
      if (previous && index > 0) index - 1,
      if (prefetch) index + 1,
    ]) {
      final part = _parts[i];
      if (part != null && part.pending != null && !part.running) {
        unawaited(process(i));
      }
    }
  }

  void durationChanged() {
    for (final entry in _parts.entries) {
      if (entry.value.pending != null && terminal(entry.key)) {
        unawaited(process(entry.key));
      }
    }
  }

  void _retainBoundary(int i, _Part part, List<DanmakuElem> items) {
    if (i == 0) return;
    final previous = _parts[i - 1];
    if (previous == null ? _fileLast != null : previous.pending == null) return;
    final limit = i * DanmakuSegment.milliseconds + windowMs;
    part.prefix = _before(items, limit);
  }

  static List<DanmakuElem> _before(List<DanmakuElem> input, int limit) =>
      input.where((e) => e.progress < limit).toList(growable: false);

  List<DanmakuElem> _next(int i, List<DanmakuElem> items) {
    final part = _parts[i + 1];
    if (part == null) return const [];
    final source = part.deferred || part.pending == null
        ? part.prefix
        : part.pending!;
    if (source.isEmpty) return const [];
    var last = 0;
    for (final item in items) {
      if (item.progress > last) last = item.progress;
    }
    return _before(source, last + windowMs);
  }

  void _finish(int i, _Part part) {
    part.pending = null;
    _parts[i + 1]?.prefix = const [];
  }

  Future<void> process(int i) async {
    if (_closed) return;
    final part = _parts[i];
    if (part == null || part.running) return;
    final items = part.pending;
    if (items == null) return;
    if (items.isEmpty) {
      _finish(i, part);
      return;
    }
    final ready = _ready(i);
    final cutoff = ready
        ? null
        : (i + 1) * DanmakuSegment.milliseconds - windowMs;
    if (cutoff != null && (part.deferred || cutoff <= 0)) return;

    part.running = true;
    if (!part.deferred) _retainBoundary(i, part, items);
    final DanmakuMergeSegmentOutput output;
    try {
      output = await merge(
        i,
        items,
        ready ? _next(i, items) : const [],
        cutoff,
      );
    } catch (error, trace) {
      if (!_closed) {
        _finish(i, part);
        onError(error, trace);
        publish(items);
      }
      return;
    } finally {
      part.running = false;
    }
    if (_closed) return;
    if (cutoff == null || output.deferredTail.isEmpty) {
      _finish(i, part);
    } else {
      part
        ..deferred = true
        ..pending = output.deferredTail;
    }
    if (output.merged.isNotEmpty) publish(output.merged);
    // The following response or duration may have arrived during phase one.
    if (!_closed && part.pending != null && _ready(i)) await process(i);
  }

  void close() {
    _closed = true;
    _parts.clear();
  }
}
