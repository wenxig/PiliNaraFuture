import 'dart:math' as math;
import 'dart:ui';

import 'package:pilinarafuture/features/danmaku/rendering/labels.dart';
import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';

typedef LabelCell = ({
  LabelStyle style,
  LabelRow source,
  Rect destination,
  double scale,
  double padding,
});

/// Index a style once while reading the cues. Sizing trials and page-local
/// duplicate checks can then use indices instead of hashing text on every pass.
final class LabelOrder {
  final _keys = <LabelStyle, int>{};
  final _indices = <int>[];
  Iterable<LabelStyle> get styles => _keys.keys;
  int get length => _indices.length;

  bool add(LabelStyle style) {
    final count = _keys.length;
    final id = _keys.putIfAbsent(style, () => count);
    _indices.add(id);
    return id == count;
  }

  void clear() {
    _keys.clear();
    _indices.clear();
  }
}

final class _Source {
  _Source(this.style, this.row);
  final LabelStyle style;
  final LabelRow row;
  LabelPage? page;
}

typedef _Slot = ({int width, int height, double scale, double padding});

/// Places each line on an integer pixel in original cue order. That keeps UV
/// sampling stable on fractional displays and consecutive sprites in one batch.
final class LabelPage {
  LabelPage._(this._heightLimit);

  final int _heightLimit;
  final cells = <LabelCell>[];
  static const _maxWidth = 2048, _maxHeight = 1024;
  int _x = 0, _y = 0, _rowHeight = 0, width = 0;
  int get height => _y + _rowHeight;
  int get bytes => width * height * 4;

  bool _insert(LabelStyle style, LabelRow source, _Slot slot) {
    final w = slot.width;
    final h = slot.height;
    final wrap = _x + w > _maxWidth;
    // A tall label can have a page of its own. The per-upload target is
    // softer than the device texture limit enforced by _slot.
    if (cells.isNotEmpty && (wrap ? height : _y) + h > _heightLimit) {
      return false;
    }
    if (wrap) {
      _y = height;
      _rowHeight = _x = 0;
    }
    cells.add((
      style: style,
      source: source,
      scale: slot.scale,
      padding: slot.padding,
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
  LabelPacking._(this.scale);
  final double scale;
  final pages = <LabelPage>[];
  int get bytes => pages.fold(0, (total, p) => total + p.bytes);

  /// Use the full display scale for ordinary text. A very wide cue can use a
  /// smaller scale without forcing its neighbours to use the same resolution.
  /// Its logical size and velocity always come from the original paragraph.
  static _Slot? _slot(Rect bounds, double desired, double stroke) {
    final maxScale = math.min(
      (LabelPage._maxWidth - 2) / (bounds.width + stroke),
      (LabelPage._maxHeight - 2) / (bounds.height + stroke),
    );
    final scale = maxScale < desired ? (maxScale * 8).floor() / 8 : desired;
    if (scale < math.min(1.0, desired)) return null;
    final padding = stroke / 2 + 1 / scale;
    final width = ((bounds.width + 2 * padding) * scale).ceil();
    final height = ((bounds.height + 2 * padding) * scale).ceil();
    if (width > LabelPage._maxWidth ||
        height > LabelPage._maxHeight ||
        width <= 0 ||
        height <= 0) {
      return null;
    }
    return (width: width, height: height, scale: scale, padding: padding);
  }

  /// Pack distinct labels first. Texture switches cost more than duplicate
  /// glyphs in a dense burst, but duplicate cells must never displace another
  /// label. Accept the page-local alternative only when it fits in full.
  static LabelPacking fit(
    Map<LabelStyle, LabelRow> rows, {
    required LabelOrder order,
    required double scale,
    required double stroke,
    required int budget,
    bool incremental = false,
  }) {
    // Smaller uploads keep look-ahead work spread across display frames.
    final height = incremental
        ? LabelPage._maxHeight ~/ 4
        : LabelPage._maxHeight;
    final sources = [
      for (final style in order.styles) _Source(style, rows[style]!),
    ];
    LabelPacking unique(double density) =>
        _pack(sources, density, stroke, height);
    var packing = unique(scale);
    while (packing.bytes > budget && packing.scale > 1) {
      final ratio = math.sqrt(budget / packing.bytes);
      final next = (packing.scale * ratio * 8).floor() / 8;
      packing = unique(math.max(1, next));
    }
    if (order.length == sources.length ||
        packing.pages.length <= 1 ||
        packing.bytes > budget) {
      return packing;
    }
    // A pressure-limited atlas can trade at most one more eighth of a
    // texel per logical pixel for a single pass in the original paint order.
    for (final density in [
      packing.scale,
      if (packing.scale < scale && packing.scale > 1) packing.scale - .125,
    ]) {
      final local = _pack(
        sources,
        density,
        stroke,
        height,
        indices: order._indices,
        limit: budget,
      );
      if (local.bytes <= budget) return local;
    }
    return packing;
  }

  static LabelPacking _pack(
    List<_Source> sources,
    double scale,
    double stroke,
    int height, {
    List<int>? indices,
    int? limit,
  }) {
    final packing = LabelPacking._(scale);
    var page = LabelPage._(height);
    var committed = 0;
    final count = indices?.length ?? sources.length;
    for (var i = 0; i < count; i++) {
      final source = sources[indices?[i] ?? i];
      if (identical(source.page, page)) continue;
      final slot = _slot(source.row.bounds, scale, stroke);
      if (slot == null) continue;
      if (!page._insert(source.style, source.row, slot)) {
        packing.pages.add(page);
        committed += page.bytes;
        if (limit != null && committed > limit) return packing;
        page = LabelPage._(height).._insert(source.style, source.row, slot);
      }
      source.page = page;
    }
    if (page.cells.isNotEmpty) packing.pages.add(page);
    return packing;
  }
}
