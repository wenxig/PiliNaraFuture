import 'package:material_ui/material_ui.dart';

/// A volume slider with its minimum at the bottom in left-to-right layouts.
class VerticalSlider extends StatelessWidget {
  const VerticalSlider({
    super.key,
    required this.value,
    this.max = 1,
    required this.onChanged,
    this.onChangeEnd,
  });

  final double value;
  final double max;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    return RotatedBox(
      quarterTurns: 3,
      child: SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 4,
          trackShape: const RoundedRectSliderTrackShape(),
          thumbShape: const RoundSliderThumbShape(),
          overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
        ),
        child: Slider(
          value: value,
          max: max,
          showValueIndicator: ShowValueIndicator.never,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
      ),
    );
  }
}
