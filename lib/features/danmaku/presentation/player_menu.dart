import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/danmaku/presentation/actions.dart';
import 'package:pilinarafuture/features/danmaku/presentation/entrance.dart';
import 'package:pilinarafuture/features/danmaku/presentation/like_control.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

const _triangleHeight = 5.6;
const _triangleBase = _triangleHeight * 2 / 3;
const _buttonHeight = 35.0 - _triangleHeight;
const _spacing = 5.0;

/// Never parse live chat as a seek command. Limit digit groups before
/// conversion and require an in-bounds timestamp on the selected source.
final _time = RegExp(
  r'(?:^|[^\d])((?:\d{1,7}[:：])?\d{1,9}[:：][0-5]?\d)(?![\d:：])',
);

Duration? danmakuTimestamp(String text, int? durationMs) {
  if (durationMs == null || durationMs <= 0) return null;
  final token = _time.firstMatch(text)?.group(1);
  if (token == null) return null;
  final time = DurationUtils.tryTimestamp(token);
  if (time == null ||
      time <= Duration.zero ||
      time.inMilliseconds >= durationMs) {
    return null;
  }
  return time;
}

typedef DanmakuMenuAnchor = ({double buttonWidth, double right, double tip});

DanmakuMenuAnchor? danmakuMenuAnchor({
  required double playerWidth,
  required double x,
  required double itemX,
  required bool canSeek,
}) {
  if (!playerWidth.isFinite ||
      !x.isFinite ||
      !itemX.isFinite ||
      x < 0 ||
      x > playerWidth) {
    return null;
  }
  final count = canSeek ? 4 : 3;
  final available = playerWidth - 2 * _spacing;
  if (available < count * 24) return null;
  final width = available.clamp(0, 40.0 * count);
  final edge = (x + width / 2).clamp(width + _spacing, playerWidth - _spacing);
  if (edge < itemX) return null;
  const inset = _buttonHeight / 2 + _triangleBase;
  return (
    buttonWidth: width / count,
    right: playerWidth - edge,
    tip: (x - edge + width).clamp(inset, width - inset),
  );
}

Positioned? danmakuMenu(
  BuildContext context, {
  required DanmakuItem<DanmakuExtra> item,
  required Offset position,
  required double playerWidth,
  required int? roomId,
  required int? durationMs,
  required Future<void> Function(Duration) seek,
  required VoidCallback close,
}) {
  final extra = item.content.extra;
  if (extra == null || (extra is LiveDanmaku) != (roomId != null)) return null;
  final seekOffset = extra is VideoDanmaku
      ? danmakuTimestamp(item.content.text, durationMs)
      : null;
  final anchor = danmakuMenuAnchor(
    playerWidth: playerWidth,
    x: position.dx,
    itemX: item.xPosition,
    canSeek: seekOffset != null,
  );
  if (anchor == null) return null;
  final width = anchor.buttonWidth;

  Widget action(Widget child, {required Future<void>? Function() onTap}) =>
      PressTarget(
        behavior: HitTestBehavior.opaque,
        onTap: () async {
          try {
            await onTap();
          } finally {
            close();
          }
        },
        child: SizedBox(
          width: width,
          height: _buttonHeight,
          child: Center(child: child),
        ),
      );

  Widget copy() => action(
    const Icon(
      size: 19,
      CustomIcons.player_dm_tip_copy,
      color: Colors.white,
    ),
    onTap: () => Utils.copyText(item.content.text),
  );
  List<Widget> buttons() {
    return switch (extra) {
      VideoDanmaku() => [
        DanmakuLikeControl(
          item: extra,
          offset: Offset(width - 10.5, 0),
          color: Colors.white,
          button: (icon, tap) => action(
            Icon(icon, size: 20, color: Colors.white),
            onTap: tap,
          ),
        ),
        copy(),
        if (item.content.selfSend)
          action(
            const Icon(
              size: 20,
              CustomIcons.player_dm_tip_recall,
              color: Colors.white,
            ),
            onTap: () => DanmakuActions.recall(item, extra),
          )
        else
          action(
            const Icon(
              size: 20,
              CustomIcons.player_dm_tip_back,
              color: Colors.white,
            ),
            onTap: () => DanmakuActions.report(context, extra: extra),
          ),
        if (seekOffset != null)
          action(
            const Icon(
              size: 18,
              Icons.gps_fixed_outlined,
              color: Colors.white,
            ),
            onTap: () => seek(seekOffset),
          ),
      ],
      LiveDanmaku() => [
        action(
          const Icon(
            size: 20,
            MdiIcons.accountOutline,
            color: Colors.white,
          ),
          onTap: () => nav.space(extra.mid),
        ),
        copy(),
        if (roomId != null)
          action(
            const Icon(
              size: 20,
              CustomIcons.player_dm_tip_back,
              color: Colors.white,
            ),
            onTap: () => DanmakuActions.reportLive(
              context,
              roomId: roomId,
              msg: item.content.text,
              extra: extra,
            ),
          ),
      ],
    };
  }

  final actions = buttons();
  return Positioned(
    key: ObjectKey(item),
    right: anchor.right,
    top: position.dy + item.height + _triangleHeight + 2,
    child: DanmakuEntrance(
      origin: Alignment(
        2 * anchor.tip / (width * actions.length) - 1,
        -1 - 2 * _triangleHeight / _buttonHeight,
      ),
      child: CustomPaint(
        painter: _TipPainter(anchor.tip),
        child: Row(mainAxisSize: MainAxisSize.min, children: actions),
      ),
    ),
  );
}

class _TipPainter extends CustomPainter {
  const _TipPainter(this.triangleCenterX);
  final double triangleCenterX;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xB3000000)
      ..style = .fill;

    final radius = size.height / 2;
    final path = Path()
      // triangle (exceed)
      ..moveTo(triangleCenterX - _triangleBase, 0)
      ..lineTo(triangleCenterX, -_triangleHeight)
      ..lineTo(triangleCenterX + _triangleBase, 0)
      // top
      ..lineTo(size.width - radius, 0)
      // right
      ..arcToPoint(
        Offset(size.width - radius, size.height),
        radius: Radius.circular(radius),
      )
      // bottom
      ..lineTo(radius, size.height)
      // left
      ..arcToPoint(
        Offset(radius, 0),
        radius: Radius.circular(radius),
      )
      ..close();

    canvas
      ..drawPath(path, paint)
      ..drawPath(
        path,
        paint
          ..color = const Color(0x7EFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.25,
      );
  }

  @override
  bool shouldRepaint(_TipPainter oldDelegate) =>
      oldDelegate.triangleCenterX != triangleCenterX;
}
