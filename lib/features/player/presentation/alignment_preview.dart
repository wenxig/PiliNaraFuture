import 'dart:ui' show ClipOp;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/control_plane.dart';

typedef DragLanding = ({PlacementPreview? placement, bool dock, Size size});

/// Only this transparent layer repaints under the finger. The preview
/// buttons, video and fixed bars stay out of pointer updates.
class AlignmentPreview extends StatelessWidget {
  const AlignmentPreview({
    super.key,
    required this.landing,
    required this.plane,
    required this.color,
    required this.snap,
    required this.child,
  });
  final ValueListenable<DragLanding?> landing;
  final ControlPlane plane;
  final Color color;
  final bool snap;
  final Widget child;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: ExcludeSemantics(
      child: RepaintBoundary(
        child: CustomPaint(
          foregroundPainter: _Guides(plane, landing, color, snap),
          child: Align(
            alignment: Alignment.topLeft,
            child: ValueListenableBuilder<DragLanding?>(
              valueListenable: landing,
              child: child,
              builder: (_, current, child) {
                final rect = current?.placement?.frame;
                if (rect == null) return const SizedBox.shrink();
                return Transform.translate(
                  offset: rect.topLeft,
                  child: SizedBox.fromSize(
                    key: const ValueKey('placement-preview'),
                    size: rect.size,
                    child: Center(
                      child: FittedBox(fit: BoxFit.scaleDown, child: child),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ),
  );
}

class _Guides extends CustomPainter {
  _Guides(this.plane, this.landing, this.color, this.snap)
    : super(repaint: landing);
  final ValueListenable<DragLanding?> landing;
  final ControlPlane plane;
  final Color color;
  final bool snap;

  @override
  void paint(Canvas canvas, Size size) {
    final current = landing.value;
    if (current == null || current.size != size || current.dock) return;
    final placement = current.placement;
    if (placement == null) return;
    final frame = placement.frame;
    final outline = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(
      RRect.fromRectAndRadius(frame, const Radius.circular(11)),
      outline,
    );
    if (!snap) return;

    final center = size.center(Offset.zero);
    final track = Paint()
      ..color = Colors.white38
      ..strokeWidth = 1;
    final guide = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    void line(bool vertical, double position, Paint paint) {
      final start = vertical ? Offset(position, 0) : Offset(0, position);
      final end = vertical
          ? Offset(position, size.height)
          : Offset(size.width, position);
      canvas.drawLine(start, end, paint);
    }

    canvas
      ..save()
      ..clipRect(plane.area.inflate(1), doAntiAlias: false);
    for (final box in plane.obstacles.followedBy([frame])) {
      canvas.clipRect(box, clipOp: ClipOp.difference, doAntiAlias: false);
    }
    line(true, center.dx, track);
    line(false, center.dy, track);
    if (placement.vertical case final x?) {
      line(true, x.line, guide);
    }
    if (placement.horizontal case final y?) {
      line(false, y.line, guide);
    }
    canvas.restore();
    if (placement.vertical case final x?) {
      canvas
        ..drawCircle(Offset(x.line, frame.top), 3, guide)
        ..drawCircle(Offset(x.line, frame.bottom), 3, guide);
    }
    if (placement.horizontal case final y?) {
      canvas
        ..drawCircle(Offset(frame.left, y.line), 3, guide)
        ..drawCircle(Offset(frame.right, y.line), 3, guide);
    }
  }

  @override
  bool shouldRepaint(_Guides oldDelegate) =>
      oldDelegate.plane != plane ||
      oldDelegate.landing != landing ||
      oldDelegate.color != color ||
      oldDelegate.snap != snap;
}
