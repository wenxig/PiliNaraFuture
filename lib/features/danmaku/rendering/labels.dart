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

  void draw(ui.Canvas canvas, ui.Offset at) {
    if (_stroke case final outline?) canvas.drawParagraph(outline, at);
    canvas.drawParagraph(_fill, at);
  }

  void dispose() {
    _fill.dispose();
    _stroke?.dispose();
  }
}

final class LabelCache {
  LabelCache(this.options);

  final DanmakuOption options;
  final _layouts = <LabelStyle, LabelLayout>{};
  final _fonts = <double, ui.ParagraphStyle>{};
  final _colors = <int, ui.TextStyle>{};
  late final _outline = _stroke();
  int _bytes = 0;
  static const _budget = 8 * 1024 * 1024;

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

  LabelLayout _shape(LabelStyle style) {
    // Limit style caches even on a stream with unbounded custom colors.
    if (_fonts.length >= 64) _fonts.clear();
    if (_colors.length >= 256) _colors.clear();
    final font = _fonts[style.scale] ??= ui.ParagraphStyle(
      textDirection: ui.TextDirection.ltr,
      fontFamily: options.fontFamily,
      fontWeight: ui.FontWeight.values[options.fontWeight],
      fontSize: options.fontSize * style.scale,
    );
    ui.Paragraph build(ui.TextStyle textStyle) {
      final builder = ui.ParagraphBuilder(font)
        ..pushStyle(textStyle)
        ..addText(style.text);
      return builder.build()
        ..layout(const ui.ParagraphConstraints(width: double.infinity));
    }

    final fill = build(
      _colors[style.color] ??= ui.TextStyle(
        color: ui.Color(0xff000000 | style.color),
      ),
    );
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

  void trim(Set<LabelLayout> pinned) {
    if (_bytes <= _budget) return;
    _layouts.removeWhere((_, layout) {
      if (_bytes <= _budget || pinned.contains(layout)) return false;
      _bytes -= layout.bytes;
      layout.dispose();
      return true;
    });
  }

  void dispose() {
    for (final layout in _layouts.values) {
      layout.dispose();
    }
    _layouts.clear();
    _fonts.clear();
    _colors.clear();
    _bytes = 0;
  }
}
