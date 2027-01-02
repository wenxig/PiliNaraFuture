import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

/// Compare the raw values for direction and the formatted labels for identity.
/// One ticker per active counter, including a burst of live reactions.
class CountTransition extends StatefulWidget {
  const CountTransition({
    super.key,
    required this.value,
    required this.label,
    this.style,
  });

  final num value;
  final String label;
  final TextStyle? style;

  @override
  State<CountTransition> createState() => _CountTransitionState();
}

class _CountTransitionState extends State<CountTransition>
    with SingleTickerProviderStateMixin {
  AnimationController? _motion;
  CountTransition? _other;
  bool _enabled = false;
  double _direction = 1;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _enabled =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    if (!_enabled) {
      _motion?.stop();
      _other = null;
    }
  }

  @override
  void didUpdateWidget(CountTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_enabled || oldWidget.label == widget.label) return;
    final motion = _motion ??= AnimationController(
      vsync: this,
      duration: AppMotion.feedback,
      reverseDuration: AppMotion.instant,
    )..addStatusListener(_settled);
    if (_other == null) {
      _direction = (widget.value - oldWidget.value).sign.toDouble();
      motion.forward(from: 0);
      _other = oldWidget;
    } else if (_other!.label == widget.label) {
      // An immediate undo (including a failed optimistic action) retraces
      // the same path. Further deltas update the text without queuing motion.
      _other = oldWidget;
      if (motion.status == AnimationStatus.reverse) {
        motion.forward();
      } else {
        motion.reverse();
      }
    }
  }

  void _settled(AnimationStatus status) {
    if (!status.isAnimating && _other != null) {
      setState(() => _other = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final other = _other;
    final current = Text(widget.label, style: widget.style);
    if (other == null) return current;
    final motion = _motion!;
    final reversing = motion.status == AnimationStatus.reverse;
    final incoming = motion.drive(CurveTween(curve: AppMotion.out));
    final outgoing = motion.drive(
      CurveTween(
        curve: Interval(
          0,
          AppMotion.instant.inMicroseconds / AppMotion.feedback.inMicroseconds,
          curve: AppMotion.out,
        ),
      ),
    );
    final shift = Tween<Offset>(
      begin: Offset(0, .12 * _direction),
      end: Offset.zero,
    ).animate(incoming);
    final fading = ReverseAnimation(outgoing);
    final previous = Text(other.label, style: other.style);
    Widget layer(Widget child, bool newer) => FadeTransition(
      opacity: newer ? incoming : fading,
      alwaysIncludeSemantics: true,
      child: newer ? SlideTransition(position: shift, child: child) : child,
    );
    return Stack(
      alignment: Alignment.center,
      children: [
        ExcludeSemantics(
          child: IgnorePointer(child: layer(previous, reversing)),
        ),
        layer(current, !reversing),
      ],
    );
  }

  @override
  void dispose() {
    _motion?.dispose();
    super.dispose();
  }
}
