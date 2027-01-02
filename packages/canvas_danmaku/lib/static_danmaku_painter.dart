import 'package:canvas_danmaku/base_danmaku_painter.dart';
import 'package:canvas_danmaku/models/danmaku_item.dart';
import 'package:material_ui/material_ui.dart';

final class StaticDanmakuPainter extends CustomPainter {
  final int count;
  final double smallFontScale;
  final double trackHeight;
  final int layoutRevision;
  final List<DanmakuItem<Object?>?> danmakuItems;
  final double staticDurationInMilliseconds;
  final double fontSize;
  final int fontWeight;
  final double strokeWidth;
  final String? fontFamily;
  final int tick;

  StaticDanmakuPainter({
    required this.count,
    required this.smallFontScale,
    required this.trackHeight,
    required this.layoutRevision,
    required this.danmakuItems,
    required this.staticDurationInMilliseconds,
    super.repaint,
    required this.fontSize,
    required this.fontWeight,
    required this.strokeWidth,
    this.fontFamily,
    required this.tick,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    for (int i = 0; i < danmakuItems.length; i++) {
      final item = danmakuItems[i];
      if (item != null) {
        item
          ..drawTick ??= tick
          ..drawParagraphIfNeeded(
            item.content.scaledSize(fontSize, smallFontScale),
            fontWeight,
            strokeWidth,
            fontFamily,
          )
          ..xPosition = (size.width - item.width) / 2;

        BaseDanmakuPainter.paintImg(
          canvas,
          item,
          item.xPosition,
          item.paintTop(trackHeight * (item.staticTrack ?? i), size.height),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant StaticDanmakuPainter oldDelegate) =>
      oldDelegate.count != count ||
      oldDelegate.layoutRevision != layoutRevision ||
      oldDelegate.fontSize != fontSize ||
      oldDelegate.fontWeight != fontWeight ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.fontFamily != fontFamily;
}
