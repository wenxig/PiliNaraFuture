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
  final pinned = <LabelLayout>{};
  final _styles = <LabelStyle>{};
  final rows = <LabelStyle, LabelRow>{};
  final _temporary = <LabelLayout>[];
  static const _lookahead = 3500;
  final _order = <LabelStyle>[];
  final _watch = Stopwatch();
  List<LabelPage> _pages = const [];
  int _next = 0, _bytes = 0;
  int? _first;
  bool _dense = false;
  int get pending => _styles.length;
  bool get _full =>
      _bytes >= LabelCache.budget || _order.length >= (_dense ? 8192 : 48);
  bool covers(int ms) =>
      _first != null && _first! > ms && _first! <= ms + _lookahead;

  void reset() {
    _first = null;
    _dense = false;
    _next = _bytes = 0;
    _pages = const [];
    _styles.clear();
    _order.clear();
    rows.clear();
    for (final layout in _temporary) {
      layout.dispose();
    }
    _temporary.clear();
    pinned.clear();
  }

  bool tick(int ms, CueTimeline timeline, TextAtlas atlas, LabelCache labels) {
    final horizon = ms + _lookahead;
    if (_pages.isNotEmpty) {
      appPerformance.measureSync(Operation.danmakuLayout, () {
        if (!atlas.prime(_pages[_next++]) || _next == _pages.length) reset();
      });
      return true;
    }
    if (!timeline.hasUpcoming(horizon)) return false;
    final preload = atlas.canPrefetch;
    if (!_dense && preload && timeline.hasBurst(horizon)) _dense = true;

    appPerformance.measureSync(Operation.danmakuLayout, () {
      appPerformance.measureSync(
        Operation.danmakuShape,
        () => _collect(timeline, horizon, labels, atlas, preload),
      );
      if (_styles.isEmpty) {
        _dense = false;
        return;
      }
      // Enforce both entry and byte limits, even for pathological repeated
      // strings. For sparse data do not wait for a distant cue before packing.
      if (!_full && timeline.hasUpcoming(horizon)) return;
      _pages = atlas.pack(rows, _styles, _order).pages;
      if (_pages.isEmpty) reset();
    });
    return true;
  }

  void _collect(
    CueTimeline timeline,
    int horizon,
    LabelCache labels,
    TextAtlas atlas,
    bool preload,
  ) {
    final budgetUs = _dense ? 4600 : 1200;
    final batch = <LabelStyle>{};
    void flush() {
      if (batch.isEmpty) return;
      final group = labels.shape(batch, _temporary);
      rows.addAll(group);
      for (final row in group.values) {
        if (pinned.add(row.layout)) _bytes += row.layout.bytes;
      }
      batch.clear();
    }

    _watch
      ..reset()
      ..start();
    for (var i = 0; i < (_dense ? 96 : 32); i++) {
      final cue = timeline.nextBefore(horizon);
      if (cue == null) break;
      final style = cue.style;
      if (cue.special != null || atlas.scale <= 0) {
        labels.resolve(style);
      } else if (preload && !atlas.contains(style)) {
        _first ??= cue.progress;
        _order.add(style);
        if (_styles.add(style)) batch.add(style);
        if (batch.length == (_dense ? 8 : 1)) flush();
        if (_full) break;
      }
      if (_watch.elapsedMicroseconds >= budgetUs) break;
    }
    flush();
    _watch.stop();
  }
}
