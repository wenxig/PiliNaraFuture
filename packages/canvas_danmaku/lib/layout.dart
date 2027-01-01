import 'dart:ui' as ui;

import 'package:canvas_danmaku/models/danmaku_content_item.dart';
import 'package:canvas_danmaku/models/danmaku_item.dart';
import 'package:canvas_danmaku/models/danmaku_option.dart';
import 'package:canvas_danmaku/utils/utils.dart';

/// Measure before reserving a lane. Only an accepted, visible comment needs
/// a raster, and it can use the same paragraph we just laid out.
final class DanmakuLayout<T> {
  DanmakuLayout(this.content, this.option, this.imageHeight);
  final DanmakuContentItem<T> content;
  final DanmakuOption option;
  final double? imageHeight;
  late final _font = content.scaledSize(option.fontSize, option.smallFontScale);
  ui.Paragraph? _paragraph;
  ui.Paragraph get _text => _paragraph ??= DmUtils.generateParagraph(
    imageHeight: imageHeight,
    content: content,
    fontSize: _font,
    fontWeight: option.fontWeight,
    fontFamily: option.fontFamily,
  );
  double get width =>
      _text.maxIntrinsicWidth + (content.selfSend ? 4 : 0) + option.strokeWidth;
  ui.Size measure() => ui.Size(width, _text.height + option.strokeWidth);
  DanmakuItem<T> create(double x, void Function() repaint) => DanmakuItem<T>(
    onNeedsPaint: repaint,
    imageHeight: imageHeight,
    xPosition: x,
    width: width,
    height: _text.height + option.strokeWidth,
    content: content,
    image: DmUtils.recordDanmakuImage(
      imageHeight: imageHeight,
      contentParagraph: _text,
      content: content,
      fontSize: _font,
      fontWeight: option.fontWeight,
      strokeWidth: option.strokeWidth,
      fontFamily: option.fontFamily,
    ),
  )..layoutImages(_text, option.strokeWidth);

  void dispose() => _paragraph?.dispose();
}
