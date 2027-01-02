import 'dart:math' show pi, max;
import 'dart:ui' show PathMetric;

import 'package:flutter/foundation.dart' show objectRuntimeType;
import 'package:material_ui/material_ui.dart';

enum DanmakuItemType { scroll, top, bottom, special }

enum DanmakuCountPosition { hidden, head, tail }

/// Optional prefix supplied by an item's extra metadata.
abstract interface class DanmakuLeadingIcon implements Listenable {
  ({IconData icon, Color color})? get leadingIcon;
}

/// A replacement for a UTF-16 range of the original, copyable text.
typedef DanmakuImage = ({
  int start,
  int end,
  double aspectRatio,
  ImageProvider provider,
});

class DanmakuContentItem<T> {
  final List<DanmakuImage> images;
  final int rows;

  /// 弹幕文本
  final String text;

  /// 弹幕颜色
  Color color;

  /// 弹幕类型
  final DanmakuItemType type;

  /// 是否为自己发送
  final bool selfSend;

  /// Mode 6 travels from the left edge to the right.
  final bool reverse;

  /// 是否为会员弹幕
  final bool isColorful;

  /// 弹幕数量
  final int? count;

  /// 数量标记显示位置
  final DanmakuCountPosition countPosition;

  /// 字体大小
  final double? fontSize;

  final bool isSmall;
  final double fontScale;

  double scaledSize(double base, double smallFontScale) =>
      base * fontScale * (isSmall ? smallFontScale : 1);

  final T? extra;

  DanmakuContentItem(
    this.text, {
    this.images = const [],
    this.rows = 1,
    this.color = Colors.white,
    this.type = DanmakuItemType.scroll,
    this.selfSend = false,
    this.reverse = false,
    this.isColorful = false,
    this.count,
    this.countPosition = DanmakuCountPosition.head,
    this.isSmall = false,
    this.fontScale = 1,
    this.fontSize,
    this.extra,
  }) : assert(rows == 1 || rows == 2);

  @override
  String toString() {
    return '${objectRuntimeType(this, "DanmakuContentItem<?>")}(text="$text", color=0x${color.toARGB32().toRadixString(16)}, type=${type.name}${count != null ? ", count=$count" : ""}, countPosition=${countPosition.name}${fontSize != null ? ", fontSize=$fontSize" : ""}${selfSend ? ", selfSend" : ""}${isColorful ? ", colorful" : ""}${extra != null ? ". extra=$extra" : ""})';
  }
}

class SpecialDanmakuContentItem<T> extends DanmakuContentItem<T> {
  final int duration;

  @override
  double get fontSize => super.fontSize!;
  final bool hasStroke;
  final Tween<double>? alphaTween;

  final Tween<double> translateXTween; // 相对坐标
  final Tween<double> translateYTween; // 相对坐标
  final int translationDuration;
  final int translationStartDelay;

  final double rotateZ;
  final Matrix4? matrix;
  final PathMetric? motionPathMetric;
  static final _motionPoints = RegExp(
    r'([ML])\s*(-?[0-9]+(?:\.[0-9]+)?)\s*,\s*(-?[0-9]+(?:\.[0-9]+)?)',
    caseSensitive: false,
  );
  static PathMetric? _path(List<dynamic> raw) {
    if (raw.length <= 14 || raw[14] is! String) return null;
    final path = Path();
    for (final point in _motionPoints.allMatches(raw[14] as String)) {
      final x = double.parse(point[2]!) / 672;
      final y = double.parse(point[3]!) / 438;
      if (!x.isFinite || !y.isFinite) return null;
      if (point[1]!.toUpperCase() == 'M') {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    return path.computeMetrics().firstOrNull;
  }

  /// Evaluate the original trajectory at the requested media time. Both the
  /// interactive and full-history renderers share the same interpolation.
  Offset relativeAt(int elapsedMs) {
    final t = easingType.transform(
      ((elapsedMs - translationStartDelay) / max(1, translationDuration)).clamp(
        0.0,
        1.0,
      ),
    );
    final metric = motionPathMetric;
    return metric?.getTangentForOffset(metric.length * t)?.position ??
        Offset(translateXTween.transform(t), translateYTween.transform(t));
  }

  final Curve easingType;

  @override
  bool get isColorful => false;
  @override
  bool get selfSend => false;
  @override
  DanmakuItemType get type => DanmakuItemType.special;

  late Rect rect;

  SpecialDanmakuContentItem(
    super.text, {
    required this.duration,
    required super.color,
    required double fontSize,
    this.hasStroke = false,
    required this.translateXTween,
    required this.translateYTween,
    this.alphaTween,
    this.rotateZ = 0,
    this.matrix,
    this.motionPathMetric,
    int? translationDuration,
    this.translationStartDelay = 0,
    super.count,
    this.easingType = Curves.linear,
    super.extra,
  }) : translationDuration = translationDuration ?? duration,
       super(fontSize: fontSize);

  factory SpecialDanmakuContentItem.fromList(
    Color color,
    double fontSize,
    List<dynamic> list, {
    double videoX = 1920,
    double videoY = 1080,
    bool disableGradient = false,
    T? extra,
  }) {
    if (list.length < 5) {
      throw const FormatException('Missing motion arguments');
    }
    if (list.length < 14) {
      list = [...list, ...List<dynamic>.filled(14 - list.length, null)];
    }
    final (startX, endX) = _toRelativePosition(list[0], list[7], videoX);
    final (startY, endY) = _toRelativePosition(list[1], list[8], videoY);
    final alphaString = list[2].toString().split('-');
    final startA = double.tryParse(alphaString[0]) ?? 1;
    final endA = double.tryParse(alphaString.last) ?? 1;
    Tween<double>? alphaTween;
    if (disableGradient || startA == endA) {
      color = color.withValues(alpha: (startA + endA) / 2);
    } else {
      color = color.withValues(alpha: startA);
      alphaTween = Tween(begin: startA, end: endA);
    }
    final duration = (_parseDouble(list[3]) * 1000).round();
    if (duration <= 0) throw const FormatException('Invalid duration');
    final text = (list[4] as String).trimRight();
    double rotateZ = _degreeToRadian(_parseInt(list[5]));
    final rotateY = _parseInt(list[6]);
    Matrix4? matrix;
    if (rotateY != 0) {
      matrix = Matrix4.identity();
      if (rotateZ != 0) {
        matrix.rotateZ(rotateZ);
        rotateZ = 0;
      }
      matrix.rotateY(_degreeToRadian(rotateY));
    }
    var translateXTween = _makeTween(startX, endX);
    var translateYTween = _makeTween(startY, endY);
    final translationDuration = _parseInt(list[9]);
    final translationStartDelay = _parseInt(list[10]);
    final hasStroke = list[11] == 1;
    // 字体
    // list[12];
    final easingType = list[13] == 1 ? Curves.easeInCubic : Curves.linear;
    return SpecialDanmakuContentItem(
      text,
      duration: duration,
      color: color,
      fontSize: fontSize,
      hasStroke: hasStroke,
      alphaTween: alphaTween,
      translateXTween: translateXTween,
      translateYTween: translateYTween,
      translationDuration: translationDuration,
      translationStartDelay: translationStartDelay,
      rotateZ: rotateZ,
      matrix: matrix,
      motionPathMetric: _path(list),
      easingType: easingType,
      extra: extra,
    );
  }

  static (double, double) _toRelativePosition(
    dynamic rawStart,
    dynamic rawEnd,
    double videoSize,
  ) {
    double toRadix(double? value, dynamic rawValue) =>
        (value! > 1 || (rawValue is String && !rawValue.contains('.')))
        ? value /= videoSize
        : value;

    double? convert(dynamic digit) => switch (digit) {
      int() => digit.toDouble(),
      double() => digit.isFinite ? digit : null,
      String() => double.tryParse(digit),
      _ => null,
    };

    double? start = convert(rawStart);
    double? end = convert(rawEnd);

    if (start == null && end == null) return const (0, 0);
    start ??= end;
    end ??= start;

    return (toRadix(start, rawStart), toRadix(end, rawEnd));
  }

  static int _parseInt(dynamic digit) => switch (digit) {
    int() => digit,
    double() => digit.toInt(),
    String() => int.tryParse(digit) ?? 0,
    _ => 0,
  };

  static double _parseDouble(dynamic digit) => switch (digit) {
    int() => digit.toDouble(),
    double() => digit,
    String() => double.tryParse(digit) ?? 0,
    _ => 0,
  };

  static Tween<T> _makeTween<T>(T start, T end) {
    return start == end
        ? ConstantTween<T>(start)
        : Tween<T>(begin: start, end: end);
  }

  static double _degreeToRadian(int degree) {
    const pi180 = pi / 180.0;
    return degree * pi180;
  }
}
