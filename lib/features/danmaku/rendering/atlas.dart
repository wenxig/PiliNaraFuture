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

  bool contains(LabelStyle style) => _sprites.containsKey(style);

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
    if (_pages.isEmpty) return;
    final keep = {
      for (final style in styles)
        if (_sprites[style] case final variants?) variants.first.image,
    };
    if (keep.isEmpty) return clear();
    for (final page in _pages.keys.toList()) {
      if (!keep.contains(page)) _evict(page);
    }
  }

  void clear() {
    for (final page in _pages.keys) {
      page.dispose();
    }
    _pages.clear();
    _sprites.clear();
    _bytes = 0;
  }

  void prepare(
    List<DanmakuCue> active,
    LabelCache labels,
    Map<LabelStyle, LabelRow> prepared,
  ) {
    if (scale <= 0 || budget <= 0) return;
    final order = LabelOrder();
    final reserved = <Image>{};
    for (final cue in active) {
      if (cue.special != null) continue;
      final sprite = _sprites[cue.style]?.first;
      if (sprite == null) {
        order.add(cue.style);
      } else {
        reserved.add(sprite.image);
      }
    }
    if (order.length == 0) return;
    appPerformance.measureSync(
      Operation.danmakuLayout,
      () => _populate(reserved, labels, order, prepared),
    );
  }

  /// Use spare space only. The visible draw plan must stay valid even if an
  /// unrelated page is added or an incoming batch suddenly becomes due.
  bool get canPrefetch =>
      scale > 0 &&
      _bytes < budget ~/ 2 &&
      pageCount < LabelPackingTask.maxPages;
  bool prime(LabelPage page) {
    if (_bytes + page.bytes > budget ||
        pageCount >= LabelPackingTask.maxPages) {
      return false;
    }
    _render(page);
    return true;
  }

  LabelPackingTask plan(
    Map<LabelStyle, LabelRow> rows,
    LabelOrder order, {
    int? available,
  }) => LabelPackingTask(
    rows,
    order: order,
    scale: scale,
    stroke: stroke,
    budget: available ?? budget - _bytes,
    incremental: available == null,
  );

  void _populate(
    Set<Image> reserved,
    LabelCache labels,
    LabelOrder order,
    Map<LabelStyle, LabelRow> prepared,
  ) {
    final available =
        budget -
        reserved.fold<int>(0, (sum, p) => sum + p.width * p.height * 4);
    if (available <= 0) return;
    final temporary = <LabelLayout>[];
    try {
      final rows = appPerformance.measureSync(
        Operation.danmakuShape,
        () => labels.shape(order.styles, temporary, prepared: prepared),
      );
      final packing = appPerformance.measureSync(
        Operation.danmakuPacking,
        () => plan(rows, order, available: available).finish(),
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
      labels.retire(temporary);
    }
  }

  Image _render(LabelPage page) => appPerformance.measureSync(
    Operation.danmakuTexture,
    () => _submit(page),
  );

  Image _submit(LabelPage page) {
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

/// Reclaim space only between bursts. The preloader discards this task as
/// soon as a seek, window change or new draw plan supersedes its input.
/// No page is released until all upcoming styles have been inspected.
final class AtlasReclaim {
  AtlasReclaim(this._atlas, this.first, Iterable<LabelStyle> styles)
    : _styles = styles.iterator;

  final TextAtlas _atlas;
  final DanmakuCue first;
  final Iterator<LabelStyle> _styles;
  final _keep = <Image>{};
  bool _missing = false;
  List<Image>? _discard;

  bool run({required bool Function() pause}) {
    if (_discard == null) {
      var count = 0;
      while (_styles.moveNext()) {
        final variants = _atlas._sprites[_styles.current];
        if (variants == null) {
          _missing = true;
        } else if (variants.length == 1) {
          // A common label may have a replica on every expired page.
          // Only a unique copy pins its page when new text needs room.
          // Missing replicas are planned again in the new cue order.
          _keep.add(variants.single.image);
        }
        if (++count % 128 == 0 && pause()) return false;
      }
      if (!_missing) return true;
      _discard = _atlas._pages.keys
          .where((page) => !_keep.contains(page))
          .toList();
    }
    final pages = _discard!;
    while (pages.isNotEmpty) {
      _atlas._evict(pages.removeLast());
      if (pause()) return false;
    }
    return true;
  }
}
