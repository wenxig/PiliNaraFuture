import 'dart:ui' as ui;

import 'package:canvas_danmaku/models/danmaku_content_item.dart';
import 'package:canvas_danmaku/utils/utils.dart';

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
    clearImage();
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
        content: content,
        fontSize: fontSize,
        fontWeight: fontWeight,
        fontFamily: fontFamily,
      );
      image = DmUtils.recordDanmakuImage(
        contentParagraph: paragraph,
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
      paragraph.dispose();
    }
  }

  @override
  String toString() {
    return 'DanmakuItem(content=$content, xPos=$xPosition, size=${ui.Size(width, height)}, drawTick=$drawTick)';
  }
}
