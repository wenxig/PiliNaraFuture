import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:canvas_danmaku/canvas_danmaku.dart';

import 'package:pilinarafuture/features/danmaku/rendering/atlas.dart';
import 'package:pilinarafuture/features/danmaku/rendering/labels.dart';
import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';

typedef DrawObserver = void Function(String id);

/// Groups consecutive sprites from the same texture without reordering
/// overlapping text, paths or fallback paragraphs. No work is deferred past
/// the frame that a cue is due to enter.
final class DrawPlan {
  final _commands = <_Command>[];
  final pinned = <LabelLayout>{};
  int get paragraphCount => _commands.whereType<_Label>().length;
  int get batchCount => _commands.length - paragraphCount;

  void clear() {
    _commands.clear();
    pinned.clear();
  }

  void rebuild(
    List<DanmakuCue> active,
    TextAtlas atlas,
    LabelCache labels,
    DanmakuOption options,
    Size size,
  ) {
    clear();
    final line = math.max(1.0, options.fontSize * options.lineHeight);
    final lanes = math.max(1, (size.height * options.area / line).floor());
    _Batch? batch;
    for (final cue in active) {
      final sprite = cue.special == null ? atlas[cue.style] : null;
      final lane = (cue.lane % lanes) * line;
      if (sprite != null) {
        if (batch == null || batch.image != sprite.image) {
          batch = _Batch(sprite.image, 1 / sprite.scale);
          _commands.add(batch);
        }
        batch.append(cue, sprite, size, lane);
      } else {
        batch = null;
        final layout = labels.resolve(cue.style);
        pinned.add(layout);
        _commands.add(_Label(cue, layout, size, lane));
      }
    }
  }

  void paint(Canvas canvas, int ms, DrawObserver? onDraw) {
    for (final command in _commands) {
      command.paint(canvas, ms, onDraw);
    }
  }
}

sealed class _Command {
  void paint(Canvas canvas, int ms, DrawObserver? onDraw);
}

final class _Motion {
  _Motion(
    this.cue,
    Size size,
    double lane,
    double width,
    double height,
    double pad,
  ) : x =
          switch (cue.mode) {
            4 || 5 => (size.width - width) / 2,
            6 => -width,
            _ => size.width,
          } -
          pad,
      y = (cue.mode == 4 ? size.height - lane - height : lane) - pad,
      speed = switch (cue.mode) {
        4 || 5 => 0,
        6 => (size.width + width) / cue.duration,
        _ => -(size.width + width) / cue.duration,
      };

  final DanmakuCue cue;
  final double x, y, speed;

  double at(int ms) => x + (ms - cue.progress) * speed;
}

final class _Batch implements _Command {
  _Batch(this.image, this.scale);
  static final _paint = Paint()..filterQuality = FilterQuality.low;
  final Image image;
  final double scale;
  final _items = <(_Motion, Rect)>[];
  late final _positions = Float32List(_items.length * 4);
  late final _rects = Float32List(_items.length * 4);
  bool _packed = false;

  void append(DanmakuCue cue, LabelSprite sprite, Size size, double lane) {
    _items.add((
      _Motion(cue, size, lane, sprite.width, sprite.height, sprite.padding),
      sprite.rect,
    ));
  }

  void _pack() {
    for (var i = 0; i < _items.length; i++) {
      final (motion, rect) = _items[i];
      final at = i * 4;
      _positions[at] = scale;
      _positions[at + 3] = motion.y;
      _rects[at] = rect.left;
      _rects[at + 1] = rect.top;
      _rects[at + 2] = rect.right;
      _rects[at + 3] = rect.bottom;
    }
    _packed = true;
  }

  @override
  void paint(Canvas canvas, int ms, DrawObserver? onDraw) {
    if (!_packed) _pack();
    // Translation along X is the only value that changes during playback.
    for (var i = 0; i < _items.length; i++) {
      _positions[i * 4 + 2] = _items[i].$1.at(ms);
    }
    canvas.drawRawAtlas(image, _positions, _rects, null, null, null, _paint);
    if (onDraw != null) {
      for (final (motion, _) in _items) {
        onDraw(motion.cue.id);
      }
    }
  }
}

final class _Label implements _Command {
  _Label(this.cue, this.layout, this.size, double lane)
    : motion = _Motion(cue, size, lane, layout.width, layout.height, 0);
  final DanmakuCue cue;
  final LabelLayout layout;
  final Size size;
  final _Motion motion;

  @override
  void paint(Canvas canvas, int ms, DrawObserver? onDraw) {
    final special = cue.special;
    if (special == null) {
      layout.draw(canvas, Offset(motion.at(ms), motion.y));
    } else {
      _drawSpecial(canvas, special, ms - cue.progress);
    }
    onDraw?.call(cue.id);
  }

  void _drawSpecial(
    Canvas canvas,
    SpecialDanmakuContentItem<void> special,
    int elapsed,
  ) {
    final fraction = elapsed / cue.duration;
    final move = special.easingType.transform(
      ((elapsed - special.translationStartDelay) /
              math.max(1, special.translationDuration))
          .clamp(0.0, 1.0),
    );
    final path = cue.path;
    final point = path?.getTangentForOffset(path.length * move)?.position;
    canvas
      ..save()
      ..translate(
        size.width * (point?.dx ?? special.translateXTween.transform(move)),
        size.height * (point?.dy ?? special.translateYTween.transform(move)),
      );
    if (special.matrix case final matrix?) canvas.transform(matrix.storage);
    if (special.rotateZ != 0) canvas.rotate(special.rotateZ);
    final alpha = special.alphaTween?.transform(fraction) ?? special.color.a;
    if (alpha < 1) {
      canvas.saveLayer(
        null,
        Paint()..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0)),
      );
    }
    layout.draw(canvas, Offset.zero);
    if (alpha < 1) canvas.restore();
    canvas.restore();
  }
}
