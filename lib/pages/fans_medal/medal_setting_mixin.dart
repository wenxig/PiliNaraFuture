import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_config_plugs/data.dart';
import 'package:pilinarafuture/pages/fans_medal/controller.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

mixin MedalSettingMixin<T extends StatefulWidget> on State<T> {
  FansMedalController get medalController;
  ThemeData? get pageTheme => null;

  Future<void> showMedalSettingDialog() async {
    if (medalController.config == null) {
      final res = await medalController.getConfigPlus();
      if (!res || !mounted) return;
    }
    final config = medalController.config!;
    showDialog(
      context: context,
      builder: (context) {
        void onChanged(String key, bool value) => medalController
            .setConfigPlus(key: key, status: !value)
            .then((success) {
              if (success && context.mounted) {
                (context as Element).markNeedsBuild();
              }
            });

        final child = SimpleDialog(
          clipBehavior: .hardEdge,
          title: Text(tr('pages.fans_medal.medal_setting_mixin.text_7ce72c08')),
          children: [
            SwitchListTile(
              dense: true,
              controlAffinity: .trailing,
              title: Text(
                tr('pages.fans_medal.medal_setting_mixin.text_69ec46cd'),
                style: const TextStyle(fontSize: 14),
              ),
              value: !config.closeSpaceMedal,
              onChanged: (value) =>
                  onChanged(ConfigPlusData.kCloseSpaceMedalKey, value),
            ),
            SwitchListTile(
              dense: true,
              controlAffinity: .trailing,
              title: Text(
                tr('pages.fans_medal.medal_setting_mixin.text_fe0b21ce'),
                style: const TextStyle(fontSize: 14),
              ),
              subtitle: Text(
                tr('pages.fans_medal.medal_setting_mixin.text_d0dc6522'),
              ),
              value: !config.closeSpaceMedal && !config.onlyShowWearing,
              onChanged: (value) => !config.closeSpaceMedal
                  ? onChanged(ConfigPlusData.kOnlyShowWearingKey, value)
                  : SmartDialog.showToast(
                      tr(
                        'pages.fans_medal.medal_setting_mixin.showtoast_392ec15d',
                      ),
                    ),
            ),
          ],
        );
        final theme = pageTheme;
        if (theme != null) {
          return Theme(data: theme, child: child);
        }
        return child;
      },
    );
  }
}
