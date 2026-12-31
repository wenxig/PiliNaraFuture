import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/widgets.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/observability/performance.dart';

import 'package:pilinarafuture/features/danmaku/rendering/atlas.dart';
import 'package:pilinarafuture/features/danmaku/rendering/draw_plan.dart';
import 'package:pilinarafuture/features/danmaku/rendering/labels.dart';
import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';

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

  bool _preschedule(int ms) {
    // Limit both time and count. A single expensive paragraph can run over
    // budget but never starts another one in the same frame.
    var warmed = false;
    _timer
      ..reset()
      ..start();
    for (var i = 0; i < 32 && _timer.elapsedMicroseconds < 900; i++) {
      final next = _timeline.nextBefore(ms + 750);
      if (next == null) break;
      if (_labels.contains(next.style) ||
          next.special == null && _atlas[next.style] != null) {
        continue;
      }
      _labels.resolve(next.style);
      warmed = true;
    }
    _timer.stop();
    return warmed;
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
