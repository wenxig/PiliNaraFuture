import 'dart:ui';

import 'package:pilinarafuture/features/danmaku/rendering/atlas.dart';
import 'package:pilinarafuture/features/danmaku/rendering/labels.dart';
import 'package:pilinarafuture/features/danmaku/rendering/packing.dart';
import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';
import 'package:pilinarafuture/observability/performance.dart';

/// Owns the unfinished look-ahead window of one scene. Prepare the shapes in
/// small steps, pack the whole window in paint order, then upload one page per
/// frame. A seek or the first due cue can interrupt any stage. Visible text
/// never waits for this queue.
final class TextPreloader {
  TextPreloader(this._labels);
  final LabelCache _labels;
  final pinned = <LabelLayout>{};
  final rows = <LabelStyle, LabelRow>{};
  final _temporary = <LabelLayout>[];
  static const _leadMs = 3500;

  // Keep the baseline behaviour for sparse comments, slow motion and scrubs.
  // At high playback rates a dense block needs enough display ticks to finish
  // its uploads. Bound speculative work to three regular lead windows.
  static int horizon(int ms, double rate) =>
      ms +
      (rate.isFinite && rate > 1
          ? (_leadMs * rate.clamp(1.0, 3.0)).round()
          : _leadMs);
  final _order = LabelOrder();
  final _watch = Stopwatch();
  List<LabelPage> _pages = const [];
  LabelPackingTask? _packing;
  AtlasReclaim? _reclaim;
  int _next = 0, _bytes = 0;
  int? _first;
  int _lastStart = 0, _firstEnd = 0;
  int? _burstUs;
  bool get _dense => _burstUs != null;

  /// Leave more than half of an interval to playback and gestures even
  /// when preparing an empty screen. Native paragraph work is indivisible.
  static int burstBudgetUs(double hz, {bool idle = false}) {
    final rate = hz.isFinite && hz > 0 ? hz : 60.0;
    final share = idle ? 480000 : 360000;
    return (share / rate).clamp(1200, idle ? 8000 : 6500).round();
  }

  int get pending => _order.styles.length;
  bool get _full =>
      _bytes >= LabelCache.budget || _order.length >= (_dense ? 8192 : 48);
  bool covers(int ms, int until) =>
      _first != null && _first! > ms && _first! <= until;

  /// A partly uploaded plan contains copies of common text on later pages.
  /// Repacking only the missing styles would discard those copies and break up
  /// batches. Finish it only while every planned cue is visible. A distant seek
  /// or a staggered window still goes through the normal active-set planner.
  void finishDue(int ms, TextAtlas atlas) {
    if (_next == 0 || ms < _lastStart || ms >= _firstEnd) return;
    appPerformance.measureSync(Operation.danmakuLayout, () {
      while (_next < _pages.length && atlas.prime(_pages[_next])) {
        _next++;
      }
    });
  }

  void reset() {
    _first = null;
    _burstUs = null;
    _next = _bytes = 0;
    _pages = const [];
    _packing = null;
    _reclaim = null;
    _order.clear();
    rows.clear();
    _labels.retire(_temporary);
    pinned.clear();
  }

  bool tick(int ms, int until, CueTimeline timeline, TextAtlas atlas) {
    final dense = _dense || timeline.hasBurst(until);
    final horizon = dense ? until : ms + _leadMs;
    final upcoming = timeline.hasUpcoming(horizon);
    final head = dense && _first == null ? timeline.queueHead : null;
    final idle = timeline.active.isEmpty;
    if (!idle || _reclaim?.first != head) _reclaim = null;
    final pressure = atlas.pageCount > 0 && !atlas.canPrefetch;
    // Keep unprepared cues in the queue while waiting for visible pages.
    final waitForSpace = pressure && dense && _first == null && !idle;
    if (_pages.isEmpty &&
        _packing == null &&
        (!upcoming || waitForSpace) &&
        _labels.retired == 0) {
      return false;
    }
    _watch
      ..reset()
      ..start();
    appPerformance.measureSync(Operation.danmakuLayout, () {
      if (_labels.retired > 0) {
        var remaining = 32;
        _labels.releaseRetired(
          pause: () => --remaining == 0 || _watch.elapsedMicroseconds >= 1200,
        );
      }
      if (_pages.isNotEmpty) {
        if (!atlas.prime(_pages[_next++]) || _next == _pages.length) reset();
        return;
      }
      if (waitForSpace) return;
      if (head != null && idle && (pressure || _reclaim != null)) {
        final task = _reclaim ??= AtlasReclaim(
          atlas,
          head,
          timeline.upcomingStyles(horizon),
        );
        final budget = burstBudgetUs(
          displayRefreshRate(PlatformDispatcher.instance),
          idle: true,
        );
        if (!task.run(pause: () => _watch.elapsedMicroseconds >= budget)) {
          return;
        }
        _reclaim = null;
      }
      final preload = atlas.canPrefetch;
      if (_dense || (preload && dense)) {
        // The first pass can share a frame with indexing thousands of cues.
        // Re-evaluate the available time if a visible cue enters or leaves.
        _burstUs = _first == null
            ? 1200
            : burstBudgetUs(
                displayRefreshRate(PlatformDispatcher.instance),
                idle: idle,
              );
      }
      if (_packing == null) {
        if (!upcoming) return;
        appPerformance.measureSync(
          Operation.danmakuShape,
          () => _collect(timeline, horizon, atlas, preload),
        );
        if (_order.length == 0) {
          _burstUs = null;
          return;
        }
        if (!_full && timeline.hasUpcoming(horizon)) return;
        _packing = atlas.plan(rows, _order);
        if (_outOfTime()) return;
      }
      final result = appPerformance.measureSync(
        Operation.danmakuPacking,
        () => _packing!.run(pause: _outOfTime),
      );
      if (result != null) {
        _packing = null;
        _pages = result.pages;
        if (_pages.isEmpty) reset();
      }
    });
    _watch.stop();
    return true;
  }

  bool _outOfTime() => _watch.elapsedMicroseconds >= (_burstUs ?? 1200);

  void _collect(
    CueTimeline timeline,
    int horizon,
    TextAtlas atlas,
    bool preload,
  ) {
    final batch = <LabelStyle>{};
    void flush() {
      if (batch.isEmpty) return;
      final group = _labels.shape(batch, _temporary);
      rows.addAll(group);
      for (final row in group.values) {
        if (pinned.add(row.layout)) _bytes += row.layout.bytes;
      }
      batch.clear();
    }

    for (var i = 0; i < (_dense ? 96 : 32); i++) {
      final cue = timeline.nextBefore(horizon);
      if (cue == null) break;
      final style = cue.style;
      if (cue.special != null || atlas.scale <= 0) {
        _labels.resolve(style);
      } else if (preload && !atlas.contains(style)) {
        if (_first == null || cue.end < _firstEnd) _firstEnd = cue.end;
        _first ??= cue.progress;
        _lastStart = cue.progress;
        if (_order.add(style)) batch.add(style);
        if (batch.length == (_dense ? 8 : 1)) flush();
        if (_full) break;
      }
      if (_outOfTime()) break;
    }
    flush();
  }
}
