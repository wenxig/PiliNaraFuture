import 'dart:collection';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/material.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/services/danmaku/archive.dart';

typedef _Style = ({String text, int color, int size, bool colorful});

class _Cue {
  _Cue(this.id, this.progress, this.mode, this.style, this.special);
  final String id;
  final int progress, mode;
  final _Style style;
  final SpecialDanmakuContentItem<void>? special;
  late final int lane = id.hashCode & 0x7fffffff;
}

// This object survives repaints. Changing a window resets only the time cursor.
class FullDanmakuScene {
  FullDanmakuScene(this.options);
  final DanmakuOption options;
  List<_Cue> _items = [];
  final _active = <_Cue>[];
  int _cursor = 0, _last = -1, _longest = 0;
  final _cache = LinkedHashMap<_Style, _Layout>();
  int _bytes = 0;
  static const _budget = 8 * 1024 * 1024;
  int get activeCount => _active.length;

  int _duration(_Cue cue) =>
      cue.special?.duration ??
      ((cue.mode == 4 || cue.mode == 5)
              ? options.staticDurationInMilliseconds
              : options.durationInMilliseconds)
          .round();

  void replace(Iterable<DanmakuElem> records) {
    final unique = <String, _Cue>{};
    for (final e in records) {
      final id = danmakuId(e);
      if (id.isEmpty || unique.containsKey(id) || e.mode < 1 || e.mode > 7)
        continue;
      SpecialDanmakuContentItem<void>? special;
      if (e.mode == 7) {
        try {
          final raw = jsonDecode(e.content) as List;
          if (raw.length < 5) continue;
          final args = [
            ...raw,
            ...List<dynamic>.filled(math.max(0, 14 - raw.length), null),
          ];
          special = SpecialDanmakuContentItem.fromList(
            Color(0xff000000 | e.color),
            e.fontsize.toDouble(),
            args,
          );
        } catch (_) {
          continue;
        }
      }
      unique[id] = _Cue(id, e.progress, e.mode, (
        text: special?.text ?? e.content,
        color: e.color,
        size: e.fontsize,
        colorful: e.colorful == DmColorfulType.VipGradualColor,
      ), special);
    }
    _items = unique.values.toList()
      ..sort((a, b) {
        final t = a.progress.compareTo(b.progress);
        return t == 0 ? a.id.compareTo(b.id) : t;
      });
    _longest = _items.fold(0, (n, c) => math.max(n, _duration(c)));
    _last = -1;
    _active.clear();
  }

  int _lowerBound(int ms) {
    var lo = 0, hi = _items.length;
    while (lo < hi) {
      final mid = (lo + hi) >>> 1;
      if (_items[mid].progress < ms) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo;
  }

  _Layout _layout(_Style style) {
    final cached = _cache[style];
    if (cached != null) return cached;
    final layout = _Layout(style, options);
    _bytes += layout.bytes;
    return _cache[style] = layout;
  }

  void paint(
    Canvas canvas,
    Size size,
    int ms, {
    void Function(String)? onDraw,
  }) {
    if (ms < _last || _last < 0 || ms - _last > 1000) {
      _cursor = _lowerBound(ms - _longest);
      _active.clear();
    } else {
      _active.removeWhere((c) => ms - c.progress >= _duration(c));
    }
    _last = ms;
    while (_cursor < _items.length && _items[_cursor].progress <= ms) {
      final cue = _items[_cursor++];
      if (ms - cue.progress < _duration(cue)) _active.add(cue);
    }
    final line = math.max(1.0, options.fontSize * options.lineHeight);
    final lanes = math.max(1, (size.height * options.area / line).floor());
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (final cue in _active) {
      final layout = _layout(cue.style);
      final elapsed = ms - cue.progress;
      final fraction = elapsed / _duration(cue);
      final lane = (cue.lane % lanes) * line;
      final special = cue.special;
      if (special != null) {
        final move = special.easingType.transform(
          ((elapsed - special.translationStartDelay) /
                  math.max(1, special.translationDuration))
              .clamp(0.0, 1.0),
        );
        canvas.save();
        canvas.translate(
          size.width * special.translateXTween.transform(move),
          size.height * special.translateYTween.transform(move),
        );
        if (special.matrix case final matrix?) canvas.transform(matrix.storage);
        if (special.rotateZ != 0) canvas.rotate(special.rotateZ);
        final alpha =
            special.alphaTween?.transform(fraction) ?? special.color.a;
        if (alpha < 1)
          canvas.saveLayer(
            null,
            Paint()
              ..color = Color.fromRGBO(255, 255, 255, alpha.clamp(0.0, 1.0)),
          );
        layout.draw(canvas, Offset.zero);
        if (alpha < 1) canvas.restore();
        canvas.restore();
      } else {
        final x = switch (cue.mode) {
          4 || 5 => (size.width - layout.width) / 2,
          6 => -layout.width + (size.width + layout.width) * fraction,
          _ => size.width - (size.width + layout.width) * fraction,
        };
        layout.draw(
          canvas,
          Offset(x, cue.mode == 4 ? size.height - lane - layout.height : lane),
        );
      }
      onDraw?.call(cue.id);
    }
    canvas.restore();
    // Bound lookahead work even when thousands of IDs arrive in one millisecond.
    for (
      var i = _cursor;
      i < math.min(_cursor + 8, _items.length) &&
          _items[i].progress <= ms + 250;
      i++
    ) {
      _layout(_items[i].style);
    }
    if (_bytes > _budget) {
      final pinned = {for (final cue in _active) cue.style};
      _cache.removeWhere((key, layout) {
        if (_bytes <= _budget || pinned.contains(key)) return false;
        _bytes -= layout.bytes;
        layout.dispose();
        return true;
      });
    }
  }

  void dispose() {
    for (final l in _cache.values) {
      l.dispose();
    }
    _cache.clear();
  }
}

class _Layout {
  _Layout(_Style style, DanmakuOption options) {
    final fontSize = options.fontSize * (style.size > 0 ? style.size / 25 : 1);
    ui.Paragraph build(ui.TextStyle textStyle) {
      final builder =
          ui.ParagraphBuilder(
              ui.ParagraphStyle(
                textDirection: TextDirection.ltr,
                fontFamily: options.fontFamily,
                fontWeight: FontWeight.values[options.fontWeight],
                fontSize: fontSize,
              ),
            )
            ..pushStyle(textStyle)
            ..addText(style.text);
      return builder.build()
        ..layout(const ui.ParagraphConstraints(width: double.infinity));
    }

    fill = build(ui.TextStyle(color: Color(0xff000000 | style.color)));
    if (options.strokeWidth > 0) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = options.strokeWidth
        ..color = Colors.black;
      if (style.colorful)
        paint.shader = const LinearGradient(
          colors: [Color(0xfff2509e), Color(0xff308bcd)],
        ).createShader(Rect.fromLTWH(0, 0, width, height));
      stroke = build(ui.TextStyle(foreground: paint));
    }
    bytes = (512 + style.text.length * 32) * (stroke == null ? 1 : 2);
  }
  late final ui.Paragraph fill;
  ui.Paragraph? stroke;
  late final int bytes;
  double get width => fill.maxIntrinsicWidth;
  double get height => fill.height;
  void draw(Canvas c, Offset at) {
    if (stroke case final p?) c.drawParagraph(p, at);
    c.drawParagraph(fill, at);
  }

  void dispose() {
    fill.dispose();
    stroke?.dispose();
  }
}

class FullDanmakuPainter extends CustomPainter {
  FullDanmakuPainter(this.scene, this.clock) : super(repaint: clock);
  final FullDanmakuScene scene;
  final ValueNotifier<int> clock;
  @override
  void paint(Canvas canvas, Size size) =>
      scene.paint(canvas, size, clock.value);
  @override
  bool shouldRepaint(FullDanmakuPainter old) => true;
}
