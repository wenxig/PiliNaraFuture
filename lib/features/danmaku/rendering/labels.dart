import 'dart:collection';
import 'dart:ui' as ui;

import 'package:canvas_danmaku/canvas_danmaku.dart';

import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';

/// Native text resources belong to one scene, never to the archived records.
/// Keep metrics in Dart so a frame does not cross the engine boundary per cue.
final class LabelLayout {
  LabelLayout(this._fill, this._stroke, int length)
    : width = _fill.maxIntrinsicWidth,
      height = _fill.height,
      bytes = (512 + length * 32) * (_stroke == null ? 1 : 2);

  final ui.Paragraph _fill;
  final ui.Paragraph? _stroke;
  final double width, height;
  final int bytes;

  LabelRow get row => (
    layout: this,
    bounds: ui.Rect.fromLTWH(0, 0, width, height),
  );

  void draw(ui.Canvas canvas, ui.Offset at) {
    if (_stroke case final outline?) canvas.drawParagraph(outline, at);
    canvas.drawParagraph(_fill, at);
  }

  void dispose() {
    _fill.dispose();
    _stroke?.dispose();
  }
}

typedef LabelRow = ({LabelLayout layout, ui.Rect bounds});

final class LabelCache {
  LabelCache(this.options);

  final DanmakuOption options;
  final _layouts = <LabelStyle, LabelLayout>{};
  final _fonts = <double, ui.ParagraphStyle>{};
  final _colors = <int, ui.TextStyle>{};
  late final _outline = _stroke();
  int _bytes = 0;
  static const budget = 8 * 1024 * 1024;

  // Multi-line layouts can span several atlas pages. Only their owner knows
  // when the final page or interrupted plan has stopped borrowing them.
  final _retired = ListQueue<LabelLayout>();
  int _retiredBytes = 0;
  static const maxRetired = 1024;
  int get retired => _retired.length;

  /// Transfer ownership of completed columns. The cache's reusable single
  /// paragraphs stay in _layouts and never enter this queue.
  void retire(List<LabelLayout> columns) {
    for (final layout in columns) {
      if (_retired.length == maxRetired ||
          _retiredBytes + layout.bytes > budget) {
        layout.dispose();
      } else {
        _retired.add(layout);
        _retiredBytes += layout.bytes;
      }
    }
    columns.clear();
  }

  /// Drain at least one entry per call. Native disposal can be expensive
  /// even after the engine has accepted the last texture.
  void releaseRetired({bool Function()? pause}) {
    while (_retired.isNotEmpty) {
      final layout = _retired.removeFirst();
      _retiredBytes -= layout.bytes;
      layout.dispose();
      if (pause != null && pause()) break;
    }
  }

  bool contains(LabelStyle style) => _layouts.containsKey(style);

  LabelLayout resolve(LabelStyle style) {
    final previous = _layouts[style];
    if (previous != null) return previous;
    final layout = _shape(style);
    _layouts[style] = layout;
    _bytes += layout.bytes;
    return layout;
  }

  ui.TextStyle _stroke([ui.Shader? shader]) => ui.TextStyle(
    foreground: ui.Paint()
      ..style = ui.PaintingStyle.stroke
      ..strokeWidth = options.strokeWidth
      ..color = const ui.Color(0xff000000)
      ..shader = shader,
  );

  ui.ParagraphStyle _font(double scale) {
    if (_fonts.length >= 64) _fonts.clear();
    return _fonts[scale] ??= ui.ParagraphStyle(
      textDirection: ui.TextDirection.ltr,
      fontFamily: options.fontFamily,
      fontWeight: ui.FontWeight.values[options.fontWeight],
      fontSize: options.fontSize * scale,
    );
  }

  ui.TextStyle _color(int color) {
    if (_colors.length >= 256) _colors.clear();
    return _colors[color] ??= ui.TextStyle(color: ui.Color(0xff000000 | color));
  }

  LabelLayout _shape(LabelStyle style) {
    final font = _font(style.scale);
    ui.Paragraph build(ui.TextStyle textStyle) {
      final builder = ui.ParagraphBuilder(font)
        ..pushStyle(textStyle)
        ..addText(style.text);
      return builder.build()
        ..layout(const ui.ParagraphConstraints(width: double.infinity));
    }

    final fill = build(_color(style.color));
    ui.Paragraph? stroke;
    if (options.strokeWidth > 0) {
      stroke = build(
        style.colorful
            ? _stroke(
                ui.Gradient.linear(
                  ui.Offset(0, fill.height / 2),
                  ui.Offset(fill.maxIntrinsicWidth, fill.height / 2),
                  const [ui.Color(0xfff2509e), ui.Color(0xff308bcd)],
                ),
              )
            : _outline,
      );
    }
    return LabelLayout(fill, stroke, style.text.length);
  }

  static final _hardBreak = RegExp(r'[\r\n\v\f\u0085\u2028\u2029]');

  /// Batch native shaping without imposing the paragraph's geometry or order
  /// on the texture packer. Lines in a group share typography, never identity.
  Map<LabelStyle, LabelRow> shape(
    Iterable<LabelStyle> missing,
    List<LabelLayout> temporary, {
    Map<LabelStyle, LabelRow>? prepared,
  }) {
    final results = <LabelStyle, LabelRow>{};
    final byScale = <double, List<LabelStyle>>{};
    final gap = (options.strokeWidth + 3).ceilToDouble();
    void single(LabelStyle style) {
      results[style] = resolve(style).row;
    }

    void flush(List<LabelStyle> group) {
      final column = group.length < 2 ? null : _column(group, gap);
      if (column == null) {
        group.forEach(single);
      } else {
        temporary.add(column.content);
        for (final (style, rect) in column.rows) {
          results[style] = (layout: column.content, bounds: rect);
        }
      }
      group.clear();
    }

    final grouped = missing.length >= 8;
    for (final style in missing) {
      if (prepared?[style] case final row?) {
        results[style] = row;
        continue;
      }
      final text = style.text;
      if (!grouped ||
          style.colorful ||
          text.isEmpty ||
          text.trimRight().length != text.length ||
          _hardBreak.hasMatch(text) ||
          contains(style)) {
        single(style);
        continue;
      }
      final group = (byScale[style.scale] ??= [])..add(style);
      if (group.length == 8) flush(group);
    }
    for (final group in byScale.values) {
      if (group.isNotEmpty) flush(group);
    }
    return results;
  }

  /// Build a short column of compatible, independent lines in two native
  /// layouts (fill and outline). A spacer line leaves the stroke and texture
  /// filtering guard band intact. Complex or ambiguous metrics use the
  /// ordinary single-label path instead.
  ({LabelLayout content, List<(LabelStyle, ui.Rect)> rows})? _column(
    List<LabelStyle> rows,
    double gap,
  ) {
    final font = _font(rows.first.scale);
    final spacer = ui.TextStyle(fontSize: gap);
    ui.Paragraph build({required bool stroke}) {
      final builder = ui.ParagraphBuilder(font);
      for (var i = 0; i < rows.length; i++) {
        if (i > 0) {
          builder
            ..pushStyle(spacer)
            ..addText('\n\n')
            ..pop();
        }
        final row = rows[i];
        builder
          ..pushStyle(stroke ? _outline : _color(row.color))
          ..addText(row.text)
          ..pop();
      }
      return builder.build()
        ..layout(const ui.ParagraphConstraints(width: double.infinity));
    }

    final fill = build(stroke: false);
    final lines = fill.computeLineMetrics();
    final rects = <ui.Rect>[];
    var y = 0.0;
    for (final (i, line) in lines.indexed) {
      if (i.isOdd) {
        if (line.height < gap || line.width != 0) break;
      } else {
        if (line.width <= 0 || line.left != 0) break;
        rects.add(ui.Rect.fromLTWH(0, y, line.width, line.height));
      }
      y += line.height;
    }
    if (rects.length != rows.length ||
        lines.length != rows.length * 2 - 1 ||
        (y - fill.height).abs() > 0.01) {
      fill.dispose();
      return null;
    }
    final stroke = options.strokeWidth > 0 ? build(stroke: true) : null;
    return (
      content: LabelLayout(
        fill,
        stroke,
        rows.fold<int>(0, (n, item) => n + item.text.length),
      ),
      rows: [for (var i = 0; i < rows.length; i++) (rows[i], rects[i])],
    );
  }

  void trim(Set<LabelLayout> pinned, Set<LabelLayout> warming) {
    if (_bytes <= budget) return;
    _layouts.removeWhere((_, layout) {
      if (_bytes <= budget ||
          pinned.contains(layout) ||
          warming.contains(layout)) {
        return false;
      }
      _bytes -= layout.bytes;
      layout.dispose();
      return true;
    });
  }

  void dispose() {
    releaseRetired();
    for (final layout in _layouts.values) {
      layout.dispose();
    }
    _layouts.clear();
    _fonts.clear();
    _colors.clear();
    _bytes = 0;
  }
}
