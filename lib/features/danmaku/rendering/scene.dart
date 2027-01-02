import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/features/danmaku/rendering/atlas.dart';
import 'package:pilinarafuture/features/danmaku/rendering/draw_plan.dart';
import 'package:pilinarafuture/features/danmaku/rendering/labels.dart';
import 'package:pilinarafuture/features/danmaku/rendering/preloader.dart';
import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/observability/performance.dart';

/// Owns the index, native resources and current draw plan of one player.
final class FullDanmakuScene {
  FullDanmakuScene(
    this.options, {
    this.playbackRate,
    double atlasScale = 0,
    int atlasBudget = TextAtlas.defaultBudget,
  }) : _atlas = TextAtlas(atlasScale, options.strokeWidth, budget: atlasBudget),
       _timeline = CueTimeline(options),
       _labels = LabelCache(options);

  final DanmakuOption options;
  final double Function()? playbackRate;
  final CueTimeline _timeline;
  final TextAtlas _atlas;
  final LabelCache _labels;
  final _plan = DrawPlan();
  late final _preloader = TextPreloader(_labels);
  Size? _size;
  int _revision = 0;

  int get activeCount => _timeline.active.length;
  int get atlasBytes => _atlas.bytes;
  Map<String, num> get renderingStats => {
    'pages': _atlas.pageCount,
    'pending': _preloader.pending,
    'retired': _labels.retired,
    'replicas': _atlas.copies,
    'minimumScale': _atlas.minimumScale,
    'batches': _plan.batchCount,
    'paragraphs': _plan.paragraphCount,
  };

  void replace(Iterable<DanmakuElem> records) {
    appPerformance.measureSync(Operation.danmakuIndex, () {
      _preloader.reset();
      _timeline.replace(records);
      _plan.clear();
      _atlas.retain(_timeline.styles);
      if (_timeline.styles.isEmpty) _labels.releaseRetired();
      _revision++;
    });
  }

  void paint(
    Canvas canvas,
    Size size,
    int ms, {
    void Function(String)? onDraw,
  }) {
    final until = TextPreloader.horizon(ms, playbackRate?.call() ?? 1);
    final keep = _preloader.covers(ms, until);
    final changed = _timeline.advance(ms, retainLookahead: keep);
    if (changed) {
      if (!keep) _preloader.finishDue(ms, _atlas);
      _atlas.prepare(_timeline.active, _labels, _preloader.rows);
    }
    if (!keep && _preloader.pending > 0) {
      _preloader.reset();
      _timeline.revisitUpcoming();
    }
    if (changed || size != _size) {
      _size = size;
      _plan.rebuild(_timeline.active, _atlas, _labels, options, size);
    }
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    _plan.paint(canvas, ms, onDraw);
    canvas.restore();
    final warmed = _preloader.tick(ms, until, _timeline, _atlas);
    if (changed || warmed) _labels.trim(_plan.pinned, _preloader.pinned);
  }

  void dispose() {
    _preloader.reset();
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
