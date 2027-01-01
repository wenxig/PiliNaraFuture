import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/features/danmaku/rendering/atlas.dart';
import 'package:pilinarafuture/features/danmaku/rendering/draw_plan.dart';
import 'package:pilinarafuture/features/danmaku/rendering/labels.dart';
import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/observability/performance.dart';

/// Owns the index, native resources and current draw plan of one player.
final class FullDanmakuScene {
  FullDanmakuScene(
    this.options, {
    double atlasScale = 0,
    int atlasBudget = TextAtlas.defaultBudget,
  }) : _atlas = TextAtlas(atlasScale, options.strokeWidth, budget: atlasBudget),
       _timeline = CueTimeline(options),
       _labels = LabelCache(options);

  final DanmakuOption options;
  final CueTimeline _timeline;
  final TextAtlas _atlas;
  final LabelCache _labels;
  final _plan = DrawPlan();
  final _timer = Stopwatch();
  Size? _size;
  int _revision = 0;

  int get activeCount => _timeline.active.length;
  int get atlasBytes => _atlas.bytes;
  Map<String, num> get renderingStats => {
    'pages': _atlas.pageCount,
    'replicas': _atlas.copies,
    'minimumScale': _atlas.minimumScale,
    'batches': _plan.batchCount,
    'paragraphs': _plan.paragraphCount,
  };

  void replace(Iterable<DanmakuElem> records) {
    appPerformance.measureSync(Operation.danmakuIndex, () {
      _timeline.replace(records);
      _plan.clear();
      _atlas.retain(_timeline.styles);
      _revision++;
    });
  }

  void paint(
    Canvas canvas,
    Size size,
    int ms, {
    void Function(String)? onDraw,
  }) {
    final changed = _timeline.advance(ms);
    if (changed) _atlas.prepare(_timeline.active, _labels);
    if (changed || size != _size) {
      _size = size;
      _plan.rebuild(_timeline.active, _atlas, _labels, options, size);
    }
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _plan.paint(canvas, ms, onDraw);
    canvas.restore();
    final warmed = _preschedule(ms);
    if (changed || warmed) _labels.trim(_plan.pinned);
  }

  int _batchSize = 8;

  bool _preschedule(int ms) {
    final horizon = ms + 3500;
    if (!_timeline.hasUpcoming(horizon)) return false;
    final preload = _atlas.canPrefetch;
    // At most one small group per display frame. If the preceding group was
    // expensive (font fallback, a cold GPU), decrease the following one.
    final batch = <LabelStyle>{};
    var shaped = 0;
    _timer
      ..reset()
      ..start();
    for (var i = 0; i < 32 && batch.length + shaped < _batchSize; i++) {
      final next = _timeline.nextBefore(horizon);
      if (next == null) break;
      final style = next.style;
      if (next.special == null) {
        if (_atlas.prepared(style)) continue;
        if (preload) {
          batch.add(style);
          continue;
        }
        // Under pressure, group the visible labels together when due.
        if (_atlas.scale > 0) continue;
      }
      if (!_labels.contains(style)) {
        _labels.resolve(style);
        shaped++;
        if (_timer.elapsedMicroseconds >= 1200) break;
      }
    }
    _atlas.prefetch(batch, _labels, flush: !_timeline.hasUpcoming(horizon));
    _timer.stop();
    if (batch.isEmpty && shaped == 0) return false;
    if (_timer.elapsedMicroseconds > 2000) {
      _batchSize = (_batchSize ~/ 2).clamp(1, 8);
    } else if (_timer.elapsedMicroseconds < 1400 && _batchSize < 8) {
      _batchSize++;
    }
    return true;
  }

  void dispose() {
    _plan.clear();
    _labels.dispose();
    _atlas.dispose();
  }
}

final class FullDanmakuPainter extends CustomPainter {
  FullDanmakuPainter(this.scene, this.clock)
    : _revision = scene._revision,
      super(repaint: clock);

  final FullDanmakuScene scene;
  final ValueNotifier<int> clock;
  final int _revision;

  @override
  void paint(Canvas canvas, Size size) =>
      scene.paint(canvas, size, clock.value);

  @override
  bool shouldRepaint(FullDanmakuPainter old) =>
      scene != old.scene || clock != old.clock || _revision != old._revision;
}
