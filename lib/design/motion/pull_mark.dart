import 'package:material_ui/material_ui.dart';

/// One leading-edge overlay. Moving the mark never relays out the scroll view
/// or changes the dimensions of the progress painter.
class PullMark extends StatelessWidget {
  const PullMark({
    super.key,
    required this.travel,
    required this.scale,
    required this.busy,
    required this.gap,
  });

  static const diameter = 49.0;
  static const limit = 1.5;
  static double triggerDistance(double gap) => diameter + gap;

  final Animation<double> travel;
  final Animation<double> scale;
  final bool busy;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final spinning =
        busy &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    final primary = ColorScheme.of(context).primary;
    return IgnorePointer(
      child: ClipRect(
        child: Align(
          alignment: Alignment.topCenter,
          child: AnimatedBuilder(
            animation: travel,
            builder: (_, _) {
              final position = travel.value;
              return Transform.translate(
                offset: Offset(0, triggerDistance(gap) * position - diameter),
                child: ScaleTransition(
                  scale: scale,
                  child: SizedBox.square(
                    dimension: diameter,
                    child: RefreshProgressIndicator(
                      value: spinning ? null : position / limit * .75,
                      color: primary.withValues(
                        alpha: primary.a * position.clamp(0, 1),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
