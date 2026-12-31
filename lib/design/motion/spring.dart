import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Use the same response for the surface, its contents and the disclosure icon.
SpringSimulation disclosureSpring(double value, double velocity, bool open) {
  return SpringSimulation(
    SpringDescription.withDampingRatio(mass: 1, stiffness: open ? 900 : 1225),
    value,
    open ? 1 : 0,
    velocity,
    snapToEnd: true,
    tolerance: const Tolerance(distance: .001, velocity: .04),
  );
}

/// Supplies a continuous, reversible timeline to a transition or painter.
/// The child can subscribe directly without rebuilding this subtree each tick.
class SpringProgress extends StatefulWidget {
  const SpringProgress({super.key, required this.open, required this.builder});

  final bool open;
  final Widget Function(BuildContext, Animation<double>) builder;

  @override
  State<SpringProgress> createState() => _SpringProgressState();
}

class _SpringProgressState extends State<SpringProgress>
    with SingleTickerProviderStateMixin {
  late final _progress = AnimationController(
    vsync: this,
    value: widget.open ? 1 : 0,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = widget.open ? 1 : 0;
    }
  }

  @override
  void didUpdateWidget(SpringProgress oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.open == oldWidget.open) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = widget.open ? 1 : 0;
      return;
    }
    final spring = disclosureSpring(
      _progress.value,
      _progress.velocity,
      widget.open,
    );
    if (widget.open) {
      _progress.animateWith(spring);
    } else {
      _progress.animateBackWith(spring);
    }
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _progress.view);

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }
}

/// Keep content at its final layout width while its rounded aperture grows
/// from the control. Unmount only at rest, and release input on the first frame.
