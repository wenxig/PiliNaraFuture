import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/handle_drag.dart';
import 'package:pilinarafuture/design/motion/spring.dart';
import 'package:pilinarafuture/i18n/strings.dart';

/// The logical depth determines the line colour and semantics. Bound only the
/// visual inset to keep the reply readable at deep levels or in a narrow pane.
class ReplyThreadedIndentBox extends StatefulWidget {
  const ReplyThreadedIndentBox({
    super.key,
    required this.depth,
    required this.colors,
    this.divColor,
    this.onTapLine,
    this.onScrollLeft,
    required this.child,
  }) : assert(depth >= 0);

  final int depth;
  final List<Color> colors;
  final Color? divColor;
  final VoidCallback? onTapLine;
  final VoidCallback? onScrollLeft;
  final Widget child;

  @override
  State<ReplyThreadedIndentBox> createState() => _IndentState();
}

const _step = 8.0;
const _travel = 60.0;

class _IndentState extends State<ReplyThreadedIndentBox>
    with SingleTickerProviderStateMixin {
  late final _slide = AnimationController(vsync: this);
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduced =
        MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    if (_reduced && _slide.isAnimating) _slide.value = 0;
  }

  @override
  void didUpdateWidget(ReplyThreadedIndentBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.depth != oldWidget.depth || widget.onScrollLeft == null) {
      _slide.value = 0;
    }
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  void _return([double velocity = 0]) {
    if (_reduced || _slide.value == 0) {
      _slide.value = 0;
      return;
    }
    _slide.animateBackWith(disclosureSpring(_slide.value, velocity, false));
  }

  void _release(double velocity) {
    final jump = _slide.value * _travel >= _travel - _step;
    _return(-velocity / _travel);
    if (jump) widget.onScrollLeft?.call();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: tr('reply.tree.level', [widget.depth + 1]),
    onScrollLeft: widget.onScrollLeft,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final budget = math.min(
          128.0,
          math.min(width * .25, math.max(_step, width - 240.0)),
        );
        final inset = math.min((widget.depth + 1) * _step, budget);
        final lineColor = widget.colors[widget.depth % widget.colors.length];
        final canJump = widget.onScrollLeft != null;
        final content = Stack(
          fit: StackFit.passthrough,
          clipBehavior: Clip.none,
          children: [
            CustomPaint(
              painter: _Lines(inset, widget.colors, lineColor, widget.divColor),
              child: Padding(
                padding: EdgeInsets.only(left: inset),
                child: widget.child,
              ),
            ),
            if (widget.onTapLine != null)
              Positioned(
                left: math.max(0.0, inset - _step),
                top: 0,
                bottom: 0,
                width: 12,
                child: InkWell(
                  excludeFromSemantics: true,
                  canRequestFocus: false,
                  onTap: widget.onTapLine,
                ),
              ),
            if (canJump)
              Positioned(
                right: -_travel,
                top: 0,
                bottom: 0,
                width: _travel,
                child: ExcludeSemantics(
                  child: ColoredBox(
                    color: lineColor,
                    child: const Icon(
                      Icons.subdirectory_arrow_left,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
          ],
        );
        if (!canJump) return content;
        return HandleDrag(
          axis: Axis.horizontal,
          trackpad: true,
          accept: (_) => true,
          onStart: _slide.stop,
          onUpdate: (dx) => _slide.value -= dx / _travel,
          onEnd: _release,
          onCancel: _return,
          child: ClipRect(
            child: AnimatedBuilder(
              animation: _slide,
              child: content,
              builder: (_, child) => Transform.translate(
                offset: Offset(-_travel * _slide.value, 0),
                child: child,
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _Lines extends CustomPainter {
  const _Lines(this.inset, this.colors, this.line, this.divider);
  final double inset;
  final List<Color> colors;
  final Color line;
  final Color? divider;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 3 || size.height < 2) return;
    final paint = Paint();
    final edge = math.max(1.5, inset - 1.5);
    if (divider case final color?) {
      canvas.drawLine(
        Offset(edge, .75),
        Offset(size.width, .75),
        paint
          ..color = color
          ..strokeWidth = 1.5,
      );
    }
    for (var k = 3; (k + 1) * _step < inset; k += 3) {
      canvas.drawCircle(
        Offset((k + 1) * _step - 3, size.height / 2),
        3,
        paint..color = colors[k % colors.length].withValues(alpha: .55),
      );
    }
    final margin = math.min(8.0, size.height / 2);
    canvas.drawLine(
      Offset(edge, margin),
      Offset(edge, size.height - margin),
      paint
        ..color = line
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_Lines oldDelegate) =>
      oldDelegate.inset != inset ||
      oldDelegate.colors != colors ||
      oldDelegate.line != line ||
      oldDelegate.divider != divider;
}
