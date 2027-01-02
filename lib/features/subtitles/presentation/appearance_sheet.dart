import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/settings_slider.dart';
import 'package:pilinarafuture/features/player/presentation/adjustment_sheet.dart';
import 'package:pilinarafuture/features/subtitles/application/appearance.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';

class SubtitleAppearanceSheet extends StatefulWidget {
  const SubtitleAppearanceSheet({super.key, required this.appearance});
  final SubtitleAppearance appearance;

  @override
  State<SubtitleAppearanceSheet> createState() =>
      _SubtitleAppearanceSheetState();
}

class _SubtitleAppearanceSheetState extends State<SubtitleAppearanceSheet> {
  SubtitleLane _lane = SubtitleLane.primary;
  @override
  Widget build(BuildContext context) {
    final lane = _lane;
    final primary = lane == SubtitleLane.primary;
    return PlayerAdjustmentSheet(
      ticks: true,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 45),
            child: Center(
              child: Text(
                tr('pages.video.widgets.header_control.text_70355c0f'),
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
          Center(
            child: SegmentedButton<SubtitleLane>(
              showSelectedIcon: false,
              style: const ButtonStyle(visualDensity: VisualDensity.compact),
              segments: [
                ButtonSegment(
                  value: .primary,
                  label: Text(
                    tr('pages.video.widgets.header_control.text_ed8689fc'),
                  ),
                ),
                ButtonSegment(
                  value: .secondary,
                  label: Text(
                    tr('pages.video.widgets.header_control.text_ea3b8c9e'),
                  ),
                ),
              ],
              selected: {lane},
              onSelectionChanged: (v) => setState(() => _lane = v.first),
            ),
          ),
          const SizedBox(height: 10),
          _row(
            lane.scale,
            'pages.video.widgets.header_control.title_2ea1777a',
            percent: true,
          ),
          _row(
            lane.fullscreenScale,
            'pages.video.widgets.header_control.title_1cc0d46b',
            percent: true,
          ),
          _row(
            lane.weight,
            'pages.video.widgets.header_control.title_6df81751',
            oneBased: true,
          ),
          _row(
            lane.stroke,
            'pages.video.widgets.header_control.title_a46d18a9',
          ),
          if (primary) ...[
            _row(
              K.subtitlePaddingH,
              'pages.video.widgets.header_control.title_7e606a88',
            ),
            _row(
              K.subtitlePaddingB,
              'pages.video.widgets.header_control.title_8cf69136',
            ),
          ] else
            _row(
              K.subtitleSecondarySpacing,
              'pages.video.widgets.header_control.title_70181183',
            ),
          _row(
            lane.opacity,
            'pages.video.widgets.header_control.title_f914a322',
            percent: true,
          ),
        ],
      ),
    );
  }

  Widget _row(
    NumericKey<num> field,
    String title, {
    bool percent = false,
    bool oneBased = false,
  }) {
    final appearance = widget.appearance;
    String number(double value) => percent
        ? (value * 100).toStringAsFixed(1)
        : switch (field) {
            DoubleKey key => key.format(value),
            IntKey() => (value.round() + (oneBased ? 1 : 0)).toString(),
          };
    String label(double value) => percent ? '${number(value)}%' : number(value);
    void preview(double v) => appearance.preview(field, v);
    final initial = field.initial.toDouble();
    return SignalBuilder(
      key: ValueKey(field),
      builder: (context) => SettingsSlider(
        min: field.min!.toDouble(),
        max: field.max!.toDouble(),
        divisions: field.divisions,
        value: appearance[field],
        formatValue: label,
        onPreview: preview,
        onCommit: preview,
        layout: (context, value, slider) => Column(
          children: [
            Row(
              children: [
                Expanded(child: Text(tr(title, [number(value)]))),
                resetPlayerValue(
                  Theme.of(context),
                  label(initial),
                  () => preview(initial),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: slider,
            ),
          ],
        ),
      ),
    );
  }
}
