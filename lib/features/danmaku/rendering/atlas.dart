import 'dart:math' as math;
import 'dart:ui';

import 'package:pilinarafuture/observability/performance.dart';

import 'package:pilinarafuture/features/danmaku/rendering/labels.dart';
import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';

typedef LabelSprite = ({
  Image image,
  Rect rect,
  double width,
  double height,
  double padding,
});

typedef _Pending = ({LabelStyle style, LabelLayout layout, Rect rect});

/// One bounded atlas per scene. A page may be shared by multiple IDs with
/// identical text. A full atlas falls back to native paragraphs without
/// filtering a single cue. Only pages outside the current draw plan can leave.
final class TextAtlas {
  TextAtlas(this.scale, this.stroke, {this.budget = defaultBudget});

  static const defaultBudget = 96 * 1024 * 1024;
  final int budget;
  final double scale, stroke;
  final _pages = <Image, List<LabelStyle>>{};
  final _sprites = <LabelStyle, LabelSprite>{};
  int _bytes = 0;
  int get bytes => _bytes;
  LabelSprite? operator [](LabelStyle style) => _sprites[style];

  void _evict(Image image) {
    for (final style in _pages.remove(image)!) {
      _sprites.remove(style);
    }
    _bytes -= image.width * image.height * 4;
    image.dispose();
  }

  void retain(Iterable<LabelStyle> styles) {
    if (_pages.isEmpty) return;
    final keep = {
      for (final style in styles)
        if (_sprites[style] case final sprite?) sprite.image,
    };
    for (final page in _pages.keys.toList()) {
      if (!keep.contains(page)) _evict(page);
    }
  }

  void dispose() {
    for (final page in _pages.keys) {
      page.dispose();
    }
    _pages.clear();
    _sprites.clear();
    _bytes = 0;
  }

  void prepare(List<DanmakuCue> active, LabelCache labels) {
    if (scale <= 0 || budget <= 0) return;
    final missing = <LabelStyle>{};
    final reserved = <Image>{};
    for (final cue in active) {
      if (cue.special != null) continue;
      final sprite = _sprites[cue.style];
      if (sprite == null) {
        missing.add(cue.style);
      } else {
        reserved.add(sprite.image);
      }
    }
    if (missing.isEmpty) return;
    appPerformance.measureSync(
      Operation.danmakuLayout,
      () => _populate(missing, reserved, labels),
    );
  }

  void _populate(
    Set<LabelStyle> missing,
    Set<Image> reserved,
    LabelCache labels,
  ) {
    final padding = stroke / 2 + 1 / scale;
    final at = Offset(padding, padding);
    var x = 0, y = 0, row = 0, width = 0;
    final pending = <_Pending>[];
    bool seal() {
      if (pending.isEmpty) return true;
      final height = y + row;
      final cost = width * height * 4;
      if (cost > budget) return false;
      if (_bytes + cost > budget) {
        for (final page in _pages.keys.toList()) {
          if (!reserved.contains(page)) _evict(page);
          if (_bytes + cost <= budget) break;
        }
      }
      if (_bytes + cost > budget) return false;
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      for (final item in pending) {
        canvas
          ..save()
          ..translate(item.rect.left, item.rect.top)
          ..scale(scale);
        item.layout.draw(canvas, at);
        canvas.restore();
      }
      final picture = recorder.endRecording();
      final image = picture.toImageSync(width, height);
      picture.dispose();
      reserved.add(image);
      _pages[image] = [for (final item in pending) item.style];
      _bytes += cost;
      for (final item in pending) {
        _sprites[item.style] = (
          rect: item.rect,
          image: image,
          padding: padding,
          width: item.layout.width,
          height: item.layout.height,
        );
      }
      pending.clear();
      x = y = row = width = 0;
      return true;
    }

    for (final style in missing) {
      final layout = labels.resolve(style);
      final w = ((layout.width + 2 * padding) * scale).ceil();
      final h = ((layout.height + 2 * padding) * scale).ceil();
      if (w > 2048 || h > 1024 || w <= 0 || h <= 0) continue;
      if (x + w > 2048) {
        x = 0;
        y += row;
        row = 0;
      }
      if (y + h > 1024 && !seal()) return;
      pending.add((
        style: style,
        layout: layout,
        rect: Rect.fromLTWH(
          x.toDouble(),
          y.toDouble(),
          w.toDouble(),
          h.toDouble(),
        ),
      ));
      x += w;
      width = math.max(width, x);
      row = math.max(row, h);
    }
    seal();
  }
}
