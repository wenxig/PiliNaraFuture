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
  LabelPage._(this._heightLimit, this._fillGaps);

  final int _heightLimit;
  final cells = <LabelCell>[];
  // A closed row no longer grows. Its unused right edge is safe for any
  // later cell that fits both dimensions. The cells list stays in paint order.
  final bool _fillGaps;
  late final _gaps = <({int x, int y, int height})>[];
  static const _maxWidth = 2048, _maxHeight = 1024;
  int _x = 0, _y = 0, _rowHeight = 0, width = 0;
  int get height => _y + _rowHeight;
  int get bytes => width * height * 4;

  bool _insert(LabelStyle style, LabelRow source, _Slot slot) {
    final w = slot.width;
    final h = slot.height;
    for (var i = 0; _fillGaps && i < _gaps.length; i++) {
      final gap = _gaps[i];
      if (w > _maxWidth - gap.x || h > gap.height) continue;
      _place(style, source, slot, gap.x, gap.y);
      _gaps[i] = (x: gap.x + w, y: gap.y, height: gap.height);
      return true;
    }
    final wrap = _x + w > _maxWidth;
    // A tall label can have a page of its own. The per-upload target is
    // softer than the device texture limit enforced by _slot.
    if (cells.isNotEmpty && (wrap ? height : _y) + h > _heightLimit) {
      return false;
    }
    if (wrap) {
      if (_fillGaps && _x < _maxWidth) {
        _gaps.add((x: _x, y: _y, height: _rowHeight));
      }
      _y = height;
      _rowHeight = _x = 0;
    }
    _place(style, source, slot, _x, _y);
    _x += w;
    _rowHeight = math.max(_rowHeight, h);
    return true;
  }

  void _place(LabelStyle style, LabelRow source, _Slot slot, int x, int y) {
    width = math.max(width, x + slot.width);
    cells.add((
      style: style,
      source: source,
      scale: slot.scale,
      padding: slot.padding,
      destination: Rect.fromLTWH(
        x.toDouble(),
        y.toDouble(),
        slot.width.toDouble(),
        slot.height.toDouble(),
      ),
    ));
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
}

/// The same operation serves visible and future cues. The look-ahead queue can
/// pause between chunks, while the visible path runs to completion. The task
/// borrows a stable order and row map, and never publishes an unfinished page.
final class LabelPackingTask {
  LabelPackingTask(
    this._rows, {
    required LabelOrder order,
    required this.scale,
    required this.stroke,
    required this.budget,
    bool incremental = false,
  }) : _incremental = incremental,
       _styles = order.styles.iterator,
       _unique = order.styles.length,
       _indices = order._indices,
       _height = incremental ? _initialHeight : LabelPage._maxHeight,
       _packing = LabelPacking._(scale);

  static const maxPages = 192;
  static const _initialHeight = LabelPage._maxHeight ~/ 4;
  // Use smaller uploads for mixed text. Return to the ordinary page size
  // before trying larger pages when copies no longer fit the memory budget.
  static const _replicaHeight = 96;
  static const _chunk = 256;
  final int _unique, budget;
  final bool _incremental;
  int _height;
  final double scale, stroke;
  final Map<LabelStyle, LabelRow> _rows;
  final Iterator<LabelStyle> _styles;
  final List<int> _indices;
  final _sources = <_Source>[];
  LabelPacking _packing;
  LabelPacking? _fallback, _result;
  late LabelPage _page = _newPage();
  int _cursor = 0, _committed = 0;

  // Slot packing for originals determines glyph density. Only improve
  // placement of replicas after that decision. Repacking the originals
  // would also change the chosen density and the size of the uploads.
  LabelPage _newPage() =>
      LabelPage._(_height, _incremental && _fallback != null);

  LabelPacking finish() => run(pause: () => false)!;

  LabelPacking? run({required bool Function() pause}) {
    while (_result == null) {
      _result = _step();
      if (_result == null && pause()) break;
    }
    return _result;
  }

  LabelPacking? _step() {
    if (_sources.length < _unique) {
      final end = math.min(_sources.length + _chunk, _unique);
      while (_sources.length < end) {
        _styles.moveNext();
        final style = _styles.current;
        _sources.add(_Source(style, _rows[style]!));
      }
      return null;
    }
    final local = _fallback != null;
    final count = local ? _indices.length : _unique;
    final end = math.min(_cursor + _chunk, count);
    final packing = _packing;
    var page = _page;
    for (var cursor = _cursor; cursor < end; cursor++) {
      final source = _sources[local ? _indices[cursor] : cursor];
      if (local && identical(source.page, page)) continue;
      final slot = LabelPacking._slot(source.row.bounds, packing.scale, stroke);
      if (slot == null) continue;
      if (!page._insert(source.style, source.row, slot)) {
        packing.pages.add(page);
        _committed += page.bytes;
        if (local && _committed > budget) return _nextTrial();
        page = _newPage().._insert(source.style, source.row, slot);
      }
      if (local) source.page = page;
    }
    _cursor = end;
    _page = page;
    if (end < count) return null;
    if (page.cells.isNotEmpty) packing.pages.add(page);
    return _nextTrial();
  }

  /// Pack distinct labels first. Only try page-local replicas when all
  /// originals fit. Never allow replicas to displace a distinct label.
  LabelPacking? _nextTrial() {
    final bytes = _packing.bytes;
    final density = _packing.scale;
    if (_fallback case final fallback?) {
      if (bytes <= budget &&
          (!_incremental || _packing.pages.length <= maxPages)) {
        return _packing;
      }
      // Small uploads are good for frame pacing, but split frequent text
      // across more pages. Try fewer boundaries before sacrificing detail
      // or falling back to one sprite per style and many page switches.
      if (_height < LabelPage._maxHeight) {
        _height = _height < _initialHeight
            ? math.min(_initialHeight, _height * 2)
            : _height * 2;
        _restart(density);
        return null;
      }
      // Under pressure try at most one more eighth of a pixel per logical
      // pixel, and only if a previous trial already required a reduction.
      if (density != fallback.scale || density >= scale || density <= 1) {
        return fallback;
      }
      _restart(density - .125);
    } else if (bytes > budget && density > 1) {
      final next = (density * math.sqrt(budget / bytes) * 8).floor() / 8;
      _restart(math.max(1, next));
    } else if (_indices.length == _unique ||
        _packing.pages.length <= 1 ||
        bytes > budget) {
      return _packing;
    } else {
      _fallback = _packing;
      if (_incremental) _height = _replicaHeight;
      _restart(density);
    }
    return null;
  }

  void _restart(double density) {
    _packing = LabelPacking._(density);
    _page = _newPage();
    _cursor = _committed = 0;
  }
}
