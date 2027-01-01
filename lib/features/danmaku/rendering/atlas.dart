import 'dart:ui';

import 'package:pilinarafuture/features/danmaku/rendering/labels.dart';
import 'package:pilinarafuture/features/danmaku/rendering/packing.dart';
import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';
import 'package:pilinarafuture/observability/performance.dart';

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
  final _sprites = <LabelStyle, List<LabelSprite>>{};
  final _warming = <LabelStyle>{};
  int get copies =>
      _sprites.values.fold(0, (n, variants) => n + variants.length - 1);
  int _bytes = 0;
  int get bytes => _bytes;
  int get pageCount => _pages.length;
  double get minimumScale => _sprites.values
      .expand((v) => v)
      .fold(
        scale,
        (current, row) => current < row.scale ? current : row.scale,
      );

  bool prepared(LabelStyle style) =>
      _sprites.containsKey(style) || _warming.contains(style);

  /// Stay on the current page when a repeated label is available there.
  LabelSprite? lookup(LabelStyle style, Image? preferred) {
    final variants = _sprites[style];
    if (variants == null) return null;
    if (preferred != null && variants.length > 1) {
      for (final sprite in variants) {
        if (sprite.image == preferred) return sprite;
      }
    }
    return variants.first;
  }

  void _evict(Image image) {
    for (final style in _pages.remove(image)!) {
      final variants = _sprites[style]!..removeWhere((s) => s.image == image);
      if (variants.isEmpty) _sprites.remove(style);
    }
    _bytes -= image.width * image.height * 4;
    image.dispose();
  }

  void retain(Iterable<LabelStyle> styles) {
    _warming.clear();
    if (_pages.isEmpty) return;
    final keep = {
      for (final style in styles)
        if (_sprites[style] case final variants?) variants.first.image,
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
    _warming.clear();
    _bytes = 0;
  }

  void prepare(List<DanmakuCue> active, LabelCache labels) {
    if (scale <= 0 || budget <= 0) return;
    final missing = <LabelStyle>{};
    final order = <LabelStyle>[];
    final reserved = <Image>{};
    for (final cue in active) {
      if (cue.special != null) continue;
      final sprite = _sprites[cue.style]?.first;
      if (sprite == null) {
        _warming.remove(cue.style);
        missing.add(cue.style);
        order.add(cue.style);
      } else {
        reserved.add(sprite.image);
      }
    }
    if (missing.isEmpty) return;
    appPerformance.measureSync(
      Operation.danmakuLayout,
      () => _populate(missing, reserved, labels, order: order),
    );
  }

  /// Use idle space only. Never invalidate the current plan in order to
  /// prepare future text. Keep room for seek targets and newly arrived data.
  bool get canPrefetch => scale > 0 && _bytes < budget ~/ 2 && pageCount < 192;

  /// Shape a little each frame, then upload one page for several groups.
  /// Only styles survive across frames. The cache may discard the underlying
  /// paragraphs at any time and prepare() always prioritizes visible cues.
  void prefetch(
    Set<LabelStyle> styles,
    LabelCache labels, {
    required bool flush,
  }) {
    if (!canPrefetch || (styles.isEmpty && _warming.isEmpty)) return;
    appPerformance.measureSync(Operation.danmakuLayout, () {
      for (final style in styles) {
        if (_warming.add(style)) labels.resolve(style);
      }
      if (_warming.length < 24 && !flush) return;
      _populate(_warming, _pages.keys.toSet(), labels);
      _warming.clear();
    });
  }

  void _populate(
    Set<LabelStyle> missing,
    Set<Image> reserved,
    LabelCache labels, {
    List<LabelStyle>? order,
  }) {
    final available =
        budget -
        reserved.fold<int>(0, (sum, p) => sum + p.width * p.height * 4);
    if (available <= 0) return;
    final temporary = <LabelLayout>[];
    try {
      final rows = labels.shape(missing, temporary);
      final packing = LabelPacking.fit(
        rows,
        styles: missing,
        order: order,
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
        reserved.add(_render(page));
      }
    } finally {
      for (final layout in temporary) {
        layout.dispose();
      }
    }
  }

  Image _render(LabelPage page) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    for (final cell in page.cells) {
      final padding = cell.padding;
      final dst = cell.destination;
      final row = cell.source;
      canvas.save();
      if (row.bounds.height != row.layout.height) {
        canvas.clipRect(dst, doAntiAlias: false);
      }
      canvas
        ..translate(dst.left, dst.top)
        ..scale(cell.scale);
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
      (_sprites[cell.style] ??= []).add((
        rect: cell.destination,
        image: image,
        padding: cell.padding,
        scale: cell.scale,
        width: cell.source.bounds.width,
        height: cell.source.bounds.height,
      ));
    }
    return image;
  }
}
