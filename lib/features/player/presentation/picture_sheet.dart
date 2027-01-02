import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/motion/count.dart';
import 'package:pilinarafuture/features/player/presentation/adjustment_sheet.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/playback/picture.dart';

class PictureSheet extends StatelessWidget {
  const PictureSheet({required this.picture, super.key});
  final PlaybackPicture picture;

  @override
  Widget build(BuildContext context) => PlayerAdjustmentSheet(
    child: ListView(
      padding: EdgeInsets.zero,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 45),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  tr('pages.video.widgets.header_mixin.text_9f1e237d'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 14),
                ),
              ),
              SignalBuilder(
                builder: (context) => iconButton(
                  tooltip: tr(
                    'pages.video.widgets.header_mixin.tooltip_6baa0e73',
                  ),
                  icon: const Icon(Icons.refresh),
                  onPressed: picture.isDefault ? null : picture.reset,
                  iconColor: Theme.of(context).colorScheme.outline,
                  size: 24,
                  iconSize: 24,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final parameter in PictureParameter.values)
          SignalBuilder(
            builder: (context) {
              final value = picture[parameter];
              final sign = value > 0 ? '+' : '';
              final label = '$sign$value';
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: CountTransition(
                            value: value,
                            label: switch (parameter) {
                              .brightness =>
                                "${tr('pages.video.widgets.header_mixin.label_8e2f643a')} $label",
                              .contrast =>
                                "${tr('pages.video.widgets.header_mixin.label_4cbc7532')} $label",
                              .saturation =>
                                "${tr('pages.video.widgets.header_mixin.label_762f17e2')} $label",
                              .gamma =>
                                "${tr('pages.video.widgets.header_mixin.label_a625ff0e')} $label",
                              .hue =>
                                "${tr('pages.video.widgets.header_mixin.label_3ff6d1c0')} $label",
                              .delay => tr(
                                'pages.video.widgets.header_mixin.text_baec0aa0',
                                [sign, value],
                              ),
                            },
                          ),
                        ),
                      ),
                      resetPlayerValue(
                        Theme.of(context),
                        0,
                        () => picture.change(parameter, 0),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Slider(
                      key: ValueKey(parameter),
                      min: parameter.min.toDouble(),
                      max: parameter.max.toDouble(),
                      divisions: parameter.divisions,
                      value: value.toDouble(),
                      label: parameter == .delay ? '$label ms' : label,
                      onChanged: (v) => picture.change(parameter, v),
                    ),
                  ),
                ],
              );
            },
          ),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            tr('pages.video.widgets.header_mixin.text_ca615436'),
            style: const TextStyle(fontSize: 12),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 4, bottom: 14),
          child: Text(
            tr('pages.video.widgets.header_mixin.text_8fc169f9'),
            style: const TextStyle(fontSize: 12),
          ),
        ),
      ],
    ),
  );
}
