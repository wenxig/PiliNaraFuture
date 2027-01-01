import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/slider_dialog.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/settings/projection.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/sound.dart';

typedef _Volume = ({bool independent, double percent});
_Volume _read(Settings settings) => (
  independent: settings.read(K.enableAppVolume),
  percent: settings.playerVolume,
);

class PlayerVolumeLabel extends StatelessWidget {
  const PlayerVolumeLabel({super.key, this.subtitle = false});
  final bool subtitle;

  @override
  Widget build(BuildContext context) => SettingsProjection<_Volume>(
    keys: const [K.enableAppVolume, K.playerVolume],
    read: _read,
    child: Builder(
      builder: (context) {
        final volume = context.watchFeature<_Volume>();
        final value = [volume.percent.toStringAsFixed(0)];
        return Text(
          volume.independent
              ? tr('volume.independent')
              : subtitle
              ? tr('volume.current', value)
              : tr('volume.label', value),
          style: subtitle ? null : const TextStyle(fontSize: 14),
        );
      },
    ),
  );
}

Future<double?> _ask(BuildContext context, String title, double initial) =>
    showAppDialog<double>(
      context: context,
      builder: (_) => SliderDialog(
        title: Text(title),
        min: 100,
        max: 300,
        divisions: 40,
        precise: 0,
        value: initial,
        suffix: '%',
      ),
    );

Future<void> showPlayerVolumeDialog(
  BuildContext context, {
  required ValueChanged<double> onChanged,
}) async {
  if (prefs.read(K.enableAppVolume)) {
    SmartDialog.showToast(tr('volume.overridden'));
    return;
  }
  final value = await _ask(context, tr('volume.title'), prefs.playerVolume);
  if (value == null || !context.mounted) return;
  if (prefs.read(K.enableAppVolume)) {
    SmartDialog.showToast(tr('volume.overridden'));
    return;
  }
  if (await saveLocalChange(() => prefs.write(K.playerVolume.to(value))) &&
      context.mounted &&
      !prefs.read(K.enableAppVolume) &&
      prefs.playerVolume == value) {
    onChanged(value);
  }
}

Future<void> showVolumeLimitDialog(
  BuildContext context,
  VoidCallback onChanged,
) async {
  final value = await _ask(context, tr('volume.limit'), prefs.maxVolume * 100);
  if (value == null || !context.mounted) return;
  if (await saveLocalChange(() => prefs.setVolumeLimit(value / 100)) &&
      context.mounted) {
    onChanged();
  }
}
