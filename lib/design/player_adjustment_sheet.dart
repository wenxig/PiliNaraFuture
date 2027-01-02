import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/i18n/strings.dart';

SliderThemeData playerSliderTheme(ThemeData theme, {bool ticks = true}) =>
    SliderThemeData(
      tickMarkShape: ticks ? null : SliderTickMarkShape.noTickMark,
      trackHeight: 10,
      padding: const .symmetric(horizontal: 6),
      trackShape: const _PlayerSliderTrackShape(),
      thumbColor: theme.colorScheme.primary,
      activeTrackColor: theme.colorScheme.primary,
      inactiveTrackColor: theme.colorScheme.onInverseSurface,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
    );

Widget resetPlayerValue(ThemeData theme, Object def, VoidCallback onPressed) {
  return iconButton(
    tooltip: tr('pages.video.widgets.header_mixin.tooltip_52abe4a1', [def]),
    icon: const Icon(Icons.refresh),
    onPressed: onPressed,
    iconColor: theme.colorScheme.outline,
    size: 24,
    iconSize: 24,
  );
}

class PlayerAdjustmentSheet extends StatelessWidget {
  const PlayerAdjustmentSheet({
    required this.child,
    this.ticks = false,
    super.key,
  });
  final bool ticks;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Material(
        clipBehavior: Clip.hardEdge,
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.all(Radius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SliderTheme(
            data: playerSliderTheme(theme, ticks: ticks),
            child: child,
          ),
        ),
      ),
    );
  }
}

class _PlayerSliderTrackShape extends RoundedRectSliderTrackShape {
  const _PlayerSliderTrackShape();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    SliderThemeData? sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    const double trackHeight = 3;
    final double trackLeft = offset.dx;
    final double trackTop =
        offset.dy + (parentBox.size.height - trackHeight) / 2;
    final double trackWidth = parentBox.size.width;
    return Rect.fromLTWH(trackLeft, trackTop, trackWidth, trackHeight);
  }
}
