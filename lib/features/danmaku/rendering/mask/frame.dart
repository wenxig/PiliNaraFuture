import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:path_parsing/path_parsing.dart';

import 'package:pilinarafuture/features/danmaku/data/mask/parser.dart';

final class DanmakuMaskFrame {
  const DanmakuMaskFrame({required this.viewBox, required this.blockedPath});

  final ui.Rect viewBox;

  /// viewBox 坐标系下的遮挡区（人像），由构造保证落在 viewBox 内
  final ui.Path blockedPath;
}

DanmakuMaskFrame? buildDanmakuMaskFrame(WebMaskFrameData data) {
  final viewBox = data.viewBox;
  final paths = data.paths;
  if (viewBox == null || paths == null) return null;
  final allowed = ui.Path();
  for (final pathData in paths) {
    final proxy = _UiPathProxy();
    writeSvgPathDataToPath(pathData.data, proxy);
    allowed.addPath(
      proxy.path.transform(_toMatrix4(pathData.transform)),
      ui.Offset.zero,
    );
  }
  final viewBoxRect = ui.Rect.fromLTWH(
    viewBox[0],
    viewBox[1],
    viewBox[2],
    viewBox[3],
  );
  final blocked = ui.Path.combine(
    ui.PathOperation.difference,
    ui.Path()..addRect(viewBoxRect),
    allowed,
  );
  // 无人像帧：不遮挡，让驱动推 null 走 Clip.none
  if (blocked.getBounds().isEmpty) return null;
  return DanmakuMaskFrame(viewBox: viewBoxRect, blockedPath: blocked);
}

final class _UiPathProxy implements PathProxy {
  final ui.Path path = ui.Path();

  @override
  void close() => path.close();

  @override
  void cubicTo(
    double x1,
    double y1,
    double x2,
    double y2,
    double x3,
    double y3,
  ) => path.cubicTo(x1, y1, x2, y2, x3, y3);

  @override
  void lineTo(double x, double y) => path.lineTo(x, y);

  @override
  void moveTo(double x, double y) => path.moveTo(x, y);
}

Float64List _toMatrix4(List<double> value) {
  return Float64List.fromList([
    value[0],
    value[1],
    0,
    0,
    value[2],
    value[3],
    0,
    0,
    0,
    0,
    1,
    0,
    value[4],
    value[5],
    0,
    1,
  ]);
}
