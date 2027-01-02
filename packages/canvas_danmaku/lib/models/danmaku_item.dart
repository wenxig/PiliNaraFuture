import 'dart:ui' as ui;

import 'package:canvas_danmaku/models/danmaku_content_item.dart';
import 'package:canvas_danmaku/utils/utils.dart';
import 'package:flutter/painting.dart';

class DanmakuItem<T> {
  /// 弹幕内容
  final DanmakuContentItem<T> content;

  /// 弹幕宽度
  double width;

  /// 弹幕高度
  double height;

  /// 弹幕水平方向位置
  double xPosition;

  /// 上次绘制时间
  int? drawTick;

  /// Present only on time-addressable video cues. Never identifies live chat.
  Object? cueKey;
  int? startMs;

  /// 弹幕布局缓存
  ui.Image? image;

  bool expired = false;

  bool suspend = false;

  /// Target lane of an existing static item retained beyond the primary
  /// slots when the viewport becomes too small for all active static items.
  int? staticTrack;

  /// Preferred location, independent of temporary collisions after shrinking.
  double? staticLaneFraction;

  @pragma("vm:prefer-inline")
  bool needRemove(bool needRemove) {
    if (needRemove) {
      dispose();
    }
    return needRemove;
  }

  void dispose() {
    if (content.extra case final DanmakuLeadingIcon prefix) {
      prefix.removeListener(_prefixChanged);
    }
    if (content.images.isNotEmpty) {
      for (final frame in _frames.values) {
        frame.dispose();
      }
      _frames.clear();
    }
    clearImage();
  }

  late final _frames = <ImageProvider, _Frame>{};
  List<ui.TextBox> _boxes = const [];
  double? imageHeight;
  Offset _origin = Offset.zero;

  void layoutImages(ui.Paragraph paragraph, double strokeWidth) {
    if (content.images.isEmpty) return;
    _boxes = paragraph.getBoxesForPlaceholders();
    _origin = Offset(
      strokeWidth / 2 + (content.selfSend ? 2 : 0),
      strokeWidth / 2,
    );
    for (final image in content.images) {
      _frames.putIfAbsent(
        image.provider,
        () => _Frame(image.provider, onNeedsPaint),
      );
    }
  }

  // Large images use normal lane scheduling. Only shift at the screen edge
  // so adjacent messages can overlap without cropping the sticker.
  double paintTop(double y, double viewportHeight) =>
      content.rows == 1 ? y : (viewportHeight - height).clamp(0.0, y);

  void paintImages(Canvas canvas, Offset position) {
    for (var i = 0; i < _boxes.length; i++) {
      final image = content.images[i];
      final frame = _frames[image.provider]!;
      final rect = _boxes[i].toRect().shift(position + _origin);
      if (frame.info case final info?) {
        paintImage(
          canvas: canvas,
          rect: rect,
          image: info.image,
          fit: BoxFit.contain,
        );
      } else {
        final painter = TextPainter(
          text: TextSpan(
            text: frame.failed
                ? content.text.substring(image.start, image.end)
                : '…',
            style: TextStyle(color: content.color, fontSize: rect.height * .6),
          ),
          textDirection: TextDirection.ltr,
          maxLines: 1,
        )..layout();
        canvas
          ..save()
          ..translate(rect.left, rect.top);
        if (painter.width > rect.width) {
          canvas.scale(rect.width / painter.width);
        }
        painter.paint(canvas, Offset.zero);
        canvas.restore();
        painter.dispose();
      }
    }
  }

  void clearImage() {
    image?.dispose();
    image = null;
  }

  final void Function()? onNeedsPaint;

  void _prefixChanged() {
    clearImage();
    onNeedsPaint?.call();
  }

  DanmakuItem({
    this.onNeedsPaint,
    this.imageHeight,
    required this.content,
    required this.height,
    required this.width,
    this.xPosition = 0,
    this.image,
    this.drawTick,
  }) {
    if (content.extra case final DanmakuLeadingIcon prefix) {
      prefix.addListener(_prefixChanged);
    }
  }

  void drawParagraphIfNeeded(
    double fontSize,
    int fontWeight,
    double strokeWidth,
    String? fontFamily,
  ) {
    if (image == null) {
      final paragraph = DmUtils.generateParagraph(
        imageHeight: imageHeight,
        content: content,
        fontSize: fontSize,
        fontWeight: fontWeight,
        fontFamily: fontFamily,
      );
      image = DmUtils.recordDanmakuImage(
        contentParagraph: paragraph,
        imageHeight: imageHeight,
        content: content,
        fontSize: fontSize,
        fontWeight: fontWeight,
        strokeWidth: strokeWidth,
        fontFamily: fontFamily,
      );
      width =
          paragraph.maxIntrinsicWidth +
          strokeWidth +
          (content.selfSend ? 4.0 : 0.0);
      height = paragraph.height + strokeWidth;
      layoutImages(paragraph, strokeWidth);
      paragraph.dispose();
    }
  }

  @override
  String toString() {
    return 'DanmakuItem(content=$content, xPos=$xPosition, size=${ui.Size(width, height)}, drawTick=$drawTick)';
  }
}

/// Listen only while the item is on screen. Animated codecs deliver new frames
/// independently of the cached text raster and the scrolling clock.
class _Frame {
  final ImageStream stream;
  late final ImageStreamListener listener;
  ImageInfo? info;
  bool failed = false;

  _Frame(ImageProvider provider, VoidCallback? repaint)
    : stream = provider.resolve(ImageConfiguration.empty) {
    listener = ImageStreamListener(
      (next, synchronous) {
        info?.dispose();
        info = next;
        if (!synchronous) repaint?.call();
      },
      onError: (Object error, StackTrace? stack) {
        failed = true;
        repaint?.call();
      },
    );
    stream.addListener(listener);
  }

  void dispose() {
    stream.removeListener(listener);
    info?.dispose();
  }
}
