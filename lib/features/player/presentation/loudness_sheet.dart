import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/motion/count.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/player/presentation/adjustment_sheet.dart';
import 'package:pilinarafuture/features/player/presentation/loudness_slider.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/playback/audio_filters.dart';
import 'package:pilinarafuture/playback/loudness.dart';

class LoudnessSheet extends StatelessWidget {
  const LoudnessSheet({
    required this.sound,
    required this.openSettings,
    super.key,
  });
  final AudioFilters sound;
  final VoidCallback openSettings;

  @override
  Widget build(BuildContext context) => PlayerAdjustmentSheet(
    child: SignalBuilder(
      builder: (context) {
        final theme = Theme.of(context);
        final controls = sound.loudness;
        final mode = controls.filters.config;
        final enabled = controls.enabled;
        final isBewlyMode = !enabled || mode == AudioNormalization.bewlyCode;
        final summary = sound.summary;
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 45),
              child: Row(
                children: [
                  iconButton(
                    tooltip: tr(
                      'pages.video.widgets.header_mixin.tooltip_4358ed37',
                    ),
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () {
                      dismissRoute(context);
                      openSettings();
                    },
                    iconColor: theme.colorScheme.outline,
                    size: 24,
                    iconSize: 20,
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        tr(
                          'pages.video.widgets.header_mixin.text_5431dc7b',
                        ),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                  iconButton(
                    tooltip: tr(
                      'pages.video.widgets.header_mixin.tooltip_ba2e93e7',
                    ),
                    icon: const Icon(Icons.refresh),
                    onPressed: controls.isDefault ? null : controls.reset,
                    iconColor: theme.colorScheme.outline,
                    size: 24,
                    iconSize: 24,
                  ),
                ],
              ),
            ),
            SwitchListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(
                tr('pages.video.widgets.header_mixin.text_8f7179f4'),
                style: const TextStyle(fontSize: 14),
              ),
              subtitle: Text(
                summary.shortStatusText,
                style: TextStyle(
                  fontSize: 12,
                  color: summary.enabled
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline,
                ),
              ),
              value: enabled,
              onChanged: controls.toggle,
            ),
            const SizedBox(height: 8),
            MotionSize(
              alignment: Alignment.topCenter,
              child: !isBewlyMode
                  ? Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              tr(
                                'pages.video.widgets.header_mixin.text_304f1135',
                                [
                                  AudioNormalization.getTitleFromConfig(
                                    mode,
                                  ),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                          TextButton(
                            onPressed: () =>
                                controls.select(AudioNormalization.bewlyCode),
                            child: Text(
                              tr(
                                'pages.video.widgets.header_mixin.text_14a73f42',
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Column(
                      children: [
                        for (final parameter in LoudnessParameter.values) ...[
                          Row(
                            children: [
                              Expanded(
                                child: CountTransition(
                                  value: parameter.read(controls.filters),
                                  label: switch (parameter) {
                                    .target => tr(
                                      'pages.video.widgets.header_mixin.text_88e3a447',
                                      [controls.filters.targetLufs],
                                    ),
                                    .strength => tr(
                                      'pages.video.widgets.header_mixin.text_c21ce017',
                                      [controls.filters.strength],
                                    ),
                                  },
                                ),
                              ),
                              resetPlayerValue(
                                theme,
                                parameter.format(parameter.initial),
                                () => controls.change(
                                  parameter,
                                  parameter.initial,
                                ),
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            child: LoudnessSlider(
                              controls: controls,
                              parameter: parameter,
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 14),
              child: Text(
                tr('pages.video.widgets.header_mixin.text_a8da4296'),
                style: TextStyle(
                  fontSize: 12,
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
          ],
        );
      },
    ),
  );
}
