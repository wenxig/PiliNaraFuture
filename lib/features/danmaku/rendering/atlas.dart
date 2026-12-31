import 'dart:ui';

import 'package:pilinarafuture/observability/performance.dart';

import 'package:pilinarafuture/features/danmaku/rendering/labels.dart';
import 'package:pilinarafuture/features/danmaku/rendering/packing.dart';
import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';

typedef LabelSprite = ({
  Image image,
  Rect rect,
  double width,
  double height,
  double padding,
  double scale,
});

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
  int get pageCount => _pages.length;
  double get minimumScale => _sprites.values.fold(
    scale,
    (current, row) => current < row.scale ? current : row.scale,
  );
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

  /// Use idle space only. Never invalidate the current plan in order to
  /// prepare future text. Keep room for seek targets and newly arrived data.
  bool get canPrefetch => scale > 0 && _bytes < budget ~/ 2 && pageCount < 192;

  void prefetch(Set<LabelStyle> styles, LabelCache labels) {
    if (!canPrefetch || styles.isEmpty) return;
    appPerformance.measureSync(
      Operation.danmakuLayout,
      () => _populate(styles, _pages.keys.toSet(), labels),
    );
  }

  void _populate(
    Set<LabelStyle> missing,
    Set<Image> reserved,
    LabelCache labels,
  ) {
    final available =
        budget -
        reserved.fold<int>(0, (sum, p) => sum + p.width * p.height * 4);
    if (available <= 0) return;
    final temporary = <LabelLayout>[];
    try {
      final rows = labels.shape(missing, temporary);
      final packing = LabelPacking.fit(
        missing,
        rows,
        scale: scale,
        stroke: stroke,
        budget: available,
      );
      for (final page in packing.pages) {
        if (page.bytes > budget) break;
        if (_bytes + page.bytes > budget) {
          for (final previous in _pages.keys.toList()) {
            if (!reserved.contains(previous)) _evict(previous);
            if (_bytes + page.bytes <= budget) break;
          }
        }
        if (_bytes + page.bytes > budget) break;
        reserved.add(_render(page, packing));
      }
    } finally {
      for (final layout in temporary) {
        layout.dispose();
      }
    }
  }

  Image _render(LabelPage page, LabelPacking packing) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final padding = packing.padding;
    for (final cell in page.cells) {
      final dst = cell.destination;
      final row = cell.source;
      canvas.save();
      if (row.bounds.height != row.layout.height) {
        canvas.clipRect(dst, doAntiAlias: false);
      }
      canvas
        ..translate(dst.left, dst.top)
        ..scale(packing.scale);
      row.layout.draw(canvas, Offset(padding, padding - row.bounds.top));
      canvas.restore();
    }
    final picture = recorder.endRecording();
    final image = picture.toImageSync(page.width, page.height);
    picture.dispose();
    final keys = _pages[image] = [];
    _bytes += page.bytes;
    for (final cell in page.cells) {
      keys.add(cell.style);
      _sprites[cell.style] = (
        rect: cell.destination,
        image: image,
        padding: padding,
        scale: packing.scale,
        width: cell.source.bounds.width,
        height: cell.source.bounds.height,
      );
    }
    return image;
  }
}
