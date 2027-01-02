import 'dart:ui' as ui;

import 'package:canvas_danmaku/base_danmaku_painter.dart';
import 'package:canvas_danmaku/models/danmaku_item.dart';
import 'package:material_ui/material_ui.dart';

final class ScrollDanmakuPainter extends BaseDanmakuPainter {
  final double smallFontScale;
  final double trackHeight;
  final int layoutRevision;
  final List<List<DanmakuItem<Object?>>> danmakuItems;
  final double durationInMilliseconds;

  const ScrollDanmakuPainter({
    required super.length,
    required this.smallFontScale,
    required this.trackHeight,
    required this.layoutRevision,
    required this.danmakuItems,
    required this.durationInMilliseconds,
    super.repaint,
    required super.fontSize,
    required super.fontWeight,
    required super.strokeWidth,
    super.fontFamily,
    required super.running,
    required super.tick,
    super.batchThreshold,
  });

  @override
  void paint(ui.Canvas canvas, ui.Size size) {
    if (size.isEmpty) return;
    final ui.PictureRecorder? pictureRecorder;
    final Canvas pictureCanvas;

    if (length > batchThreshold) {
      pictureRecorder = ui.PictureRecorder();
      pictureCanvas = Canvas(pictureRecorder);
    } else {
      pictureRecorder = null;
      pictureCanvas = canvas;
    }

    DanmakuItem<Object?>? suspend;
    int suspendIndex = 0;
    for (int index = 0; index < danmakuItems.length; index++) {
      for (var i in danmakuItems[index]) {
        if (i.expired) continue;

        if (i.suspend) {
          suspend = i;
          suspendIndex = index;
          continue;
        }

        paintDanmaku(pictureCanvas, size, i, index * trackHeight);
      }
    }

    if (suspend case final suspend?) {
      paintDanmaku(pictureCanvas, size, suspend, suspendIndex * trackHeight);
    }

    if (pictureRecorder != null) {
      final ui.Picture picture = pictureRecorder.endRecording();
      canvas.drawPicture(picture);
      picture.dispose();
    }
  }

  @override
  bool shouldRepaint(covariant ScrollDanmakuPainter oldDelegate) =>
      oldDelegate.layoutRevision != layoutRevision ||
      (tick != oldDelegate.tick && length > 0) ||
      oldDelegate.durationInMilliseconds != durationInMilliseconds ||
      super.shouldRepaint(oldDelegate);

  void paintDanmaku(
    ui.Canvas canvas,
    ui.Size size,
    DanmakuItem<Object?> item,
    double yPos,
  ) {
    item.drawParagraphIfNeeded(
      item.content.scaledSize(fontSize, smallFontScale),
      fontWeight,
      strokeWidth,
      fontFamily,
    );
    if (!item.suspend) {
      final startPosition = size.width;
      final endPosition = -item.width;

      final velocity = durationInMilliseconds.isNegative
          ? durationInMilliseconds
          : -(startPosition - endPosition) / durationInMilliseconds;
      final reverse = item.content.reverse;
      if (item.startMs case final start?) {
        final delta = (tick - start) * velocity;
        item.xPosition = reverse ? endPosition - delta : startPosition + delta;
      } else if (item.drawTick == null) {
        item.xPosition = reverse ? endPosition : startPosition;
      } else {
        final delta = (tick - item.drawTick!) * velocity;
        item.xPosition += reverse ? -delta : delta;
      }
      if (item.xPosition < endPosition || item.xPosition > startPosition) {
        item.expired = true;
        return;
      }
    } else if (item.startMs case final start?) {
      item.startMs = start + tick - (item.drawTick ?? tick);
    }

    BaseDanmakuPainter.paintImg(
      canvas,
      item,
      item.xPosition,
      item.paintTop(yPos, size.height),
    );

    item.drawTick = tick;
  }
}
