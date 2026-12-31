import 'dart:math' as math;
import 'dart:ui';

import 'package:pilinarafuture/features/danmaku/rendering/labels.dart';
import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';

typedef LabelCell = ({LabelStyle style, LabelRow source, Rect destination});

/// Places each line on an integer pixel in original cue order. That keeps UV
/// sampling stable on fractional displays and consecutive sprites in one batch.
final class LabelPage {
  final cells = <LabelCell>[];
  static const _maxWidth = 2048, _maxHeight = 1024;
  int _x = 0, _y = 0, _rowHeight = 0, width = 0;
  int get height => _y + _rowHeight;
  int get bytes => width * height * 4;

  bool insert(LabelStyle style, LabelRow source, int w, int h) {
    final wrap = _x + w > _maxWidth;
    if ((wrap ? height : _y) + h > _maxHeight) return false;
    if (wrap) {
      _y = height;
      _rowHeight = _x = 0;
    }
    cells.add((
      style: style,
      source: source,
      destination: Rect.fromLTWH(
        _x.toDouble(),
        _y.toDouble(),
        w.toDouble(),
        h.toDouble(),
      ),
    ));
    _x += w;
    width = math.max(width, _x);
    _rowHeight = math.max(_rowHeight, h);
    return true;
  }
}

final class LabelPacking {
  LabelPacking._(this.scale, this.padding);
  final double scale;
  final double padding;
  final pages = <LabelPage>[];
  int get bytes => pages.fold(0, (total, p) => total + p.bytes);

  /// Keep native density while it fits. If the alternative is a large tail
  /// of per-frame paragraph draws, use the largest fitting density down to
  /// one texel per logical pixel. Layout and motion use unscaled metrics.
  static LabelPacking fit(
    Iterable<LabelStyle> styles,
    Map<LabelStyle, LabelRow> rows, {
    required double scale,
    required double stroke,
    required int budget,
  }) {
    var packing = _pack(styles, rows, scale: scale, stroke: stroke);
    while (packing.bytes > budget && packing.scale > 1) {
      final ratio = math.sqrt(budget / packing.bytes);
      final next = (packing.scale * ratio * 8).floor() / 8;
      packing = _pack(styles, rows, scale: math.max(1, next), stroke: stroke);
    }
    return packing;
  }

  static LabelPacking _pack(
    Iterable<LabelStyle> styles,
    Map<LabelStyle, LabelRow> rows, {
    required double scale,
    required double stroke,
  }) {
    final padding = stroke / 2 + 1 / scale;
    final packing = LabelPacking._(scale, padding);
    var page = LabelPage();
    for (final style in styles) {
      final row = rows[style]!;
      final rect = row.bounds;
      final w = ((rect.width + 2 * padding) * scale).ceil();
      final h = ((rect.height + 2 * padding) * scale).ceil();
      if (w > LabelPage._maxWidth ||
          h > LabelPage._maxHeight ||
          w <= 0 ||
          h <= 0) {
        continue;
      }
      if (page.insert(style, row, w, h)) continue;
      packing.pages.add(page);
      page = LabelPage()..insert(style, row, w, h);
    }
    if (page.cells.isNotEmpty) packing.pages.add(page);
    return packing;
  }
}
