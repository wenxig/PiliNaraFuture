import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/playback/loudness.dart';

extension LoudnessLabel on LoudnessParameter {
  String format(int value) => switch (this) {
    .target => '$value LUFS',
    .strength => '$value%',
  };
}

class LoudnessSlider extends StatelessWidget {
  const LoudnessSlider({
    required this.controls,
    required this.parameter,
    super.key,
  });
  final LoudnessControl controls;
  final LoudnessParameter parameter;

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) {
      final value = parameter.read(controls.filters);
      return Slider(
        key: ValueKey(parameter),
        value: value.toDouble(),
        min: parameter.min.toDouble(),
        max: parameter.max.toDouble(),
        divisions: parameter.divisions,
        label: parameter.format(value),
        onChanged: (v) => controls.change(parameter, v),
      );
    },
  );
}
