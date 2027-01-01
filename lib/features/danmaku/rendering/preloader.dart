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
  final _rows = <LabelStyle, LabelRow>{};
  final _order = <LabelStyle>[];
  final _watch = Stopwatch();
  List<LabelPage> _pages = const [];
  int _next = 0, _bytes = 0;
  int? _first;
  bool _dense = false;
  int get pending => _styles.length;
  bool get _full =>
      _bytes >= LabelCache.budget || _order.length >= (_dense ? 8192 : 48);
  bool due(int ms) => _first != null && _first! <= ms;

  void reset() {
    _first = null;
    _dense = false;
    _next = _bytes = 0;
    _pages = const [];
    _styles.clear();
    _order.clear();
    _rows.clear();
    pinned.clear();
  }

  bool tick(int ms, CueTimeline timeline, TextAtlas atlas, LabelCache labels) {
    final horizon = ms + 3500;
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
      _pages = atlas.pack(_rows, _styles, _order).pages;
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
        if (_styles.add(style)) {
          final layout = labels.resolve(style);
          _rows[style] = layout.row;
          pinned.add(layout);
          _bytes += layout.bytes;
        }
        if (_full) break;
      }
      if (_watch.elapsedMicroseconds >= budgetUs) break;
    }
    _watch.stop();
  }
}
