import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_config_plugs/data.dart';

Future<void> showMedalSettings(BuildContext context, {ThemeData? theme}) async {
  final actor = activeAccounts.main;
  final result = await LiveHttp.liveConfigPlugs();
  if (!context.mounted ||
      !identical(actor, activeAccounts.main) ||
      ModalRoute.isCurrentOf(context) == false) {
    return;
  }
  final config = result.dataOrNull;
  if (config == null) {
    result.toast();
    return;
  }
  bool busy = false;
  await showAppDialog<void>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (context, update) {
        Future<void> onChanged(String key, bool value) async {
          if (busy || !identical(actor, activeAccounts.main)) return;
          update(() => busy = true);
          try {
            final response = await LiveHttp.liveEditPlugs(
              key: key,
              status: value ? 0 : 1,
            );
            if (!context.mounted || !identical(actor, activeAccounts.main)) {
              return;
            }
            if (!response.isSuccess) {
              response.toast();
              return;
            }
            switch (key) {
              case ConfigPlusData.kCloseSpaceMedalKey:
                config.closeSpaceMedal = !value;
              case ConfigPlusData.kOnlyShowWearingKey:
                config.onlyShowWearing = !value;
            }
          } finally {
            if (context.mounted) update(() => busy = false);
          }
        }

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
              onChanged: busy
                  ? null
                  : (value) =>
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
              onChanged: busy
                  ? null
                  : (value) => !config.closeSpaceMedal
                        ? onChanged(ConfigPlusData.kOnlyShowWearingKey, value)
                        : SmartDialog.showToast(
                            tr(
                              'pages.fans_medal.medal_setting_mixin.showtoast_392ec15d',
                            ),
                          ),
            ),
          ],
        );

        return theme == null ? child : Theme(data: theme, child: child);
      },
    ),
  );
}
