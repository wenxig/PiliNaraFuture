import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart' hide StatefulBuilder;

import 'package:pilinarafuture/common/widgets/stateful_builder.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pbenum.dart';
import 'package:pilinarafuture/http/client_ids.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/whisper_settings/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/accounts/api_type.dart';

List<SettingsModel> get privacySettings => [
  if (activeAccounts.main.isLogin) ...[
    NormalModel(
      title: tr('pages.setting.models.privacy_settings.title_731c8e5a'),
      leading: const Icon(Icons.person_outline),
      onTap: (context, setState) => nav.open<void>(RouteId.spaceSetting),
    ),
    for (final (title, type) in [
      (tr('notifications.replies'), IMSettingType.SETTING_TYPE_OLD_REPLY_ME),
      (tr('notifications.mentions'), IMSettingType.SETTING_TYPE_OLD_AT_ME),
      (tr('notifications.likes'), IMSettingType.SETTING_TYPE_OLD_RECEIVE_LIKE),
    ])
      NormalModel(
        title: title,
        leading: const Icon(Icons.notifications_outlined),
        onTap: (context, setState) => openPage<void>(
          context,
          (_) => WhisperSettingsPage(imSettingType: type),
        ),
      ),
  ],

  NormalModel(
    onTap: (context, setState) => nav.open<void>(RouteId.blackListPage),
    title: tr('pages.setting.models.privacy_settings.title_abe022e5'),
    subtitle: tr('pages.setting.models.privacy_settings.subtitle_f740dba3'),
    leading: const Icon(Icons.block),
  ),
  NormalModel(
    title: tr('pages.setting.models.privacy_settings.title_6b494e18'),
    leading: const Icon(CustomIcons.identifier_circle),
    onTap: _showBuvidDialog,
  ),
  NormalModel(
    onTap: (context, setState) {
      showAppDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            tr('pages.setting.models.privacy_settings.text_1f616a32'),
          ),
          content: SelectionArea(
            child: SingleChildScrollView(child: _getAccountDetail(context)),
          ),
          actions: [
            TextButton(
              onPressed: () => dismissRoute(context),
              child: Text(
                tr('pages.setting.models.privacy_settings.text_36f33ada'),
              ),
            ),
          ],
        ),
      );
    },
    leading: const Icon(Icons.flag_outlined),
    title: tr('pages.setting.models.privacy_settings.title_6c139cee'),
    subtitle: tr('pages.setting.models.privacy_settings.subtitle_454f318c'),
  ),
];

Widget _getAccountDetail(BuildContext context) {
  final children = <Widget>[];
  final theme = TextTheme.of(context);
  for (final i in AccountType.values) {
    final url = ApiType.apiTypeSet[i];
    if (url == null) continue;

    children
      ..add(Center(child: Text(i.title, style: theme.titleMedium)))
      ..add(Text(url.join('\n')));
  }
  return Column(
    spacing: 8,
    mainAxisSize: .min,
    crossAxisAlignment: .start,
    children: children,
  );
}

void _showBuvidDialog(BuildContext context, VoidCallback setState) {
  final filter = [
    FilteringTextInputFormatter.allow(
      RegExp(r"[a-z\d\-_]+", caseSensitive: false),
    ),
  ];
  final controllers = [
    (AnonymousAccount(), TextEditingController(text: AnonymousAccount().buvid)),
    ...accountRecords.values.map(
      (i) => (i, TextEditingController(text: i.buvid)),
    ),
  ];
  showAppDialog<bool>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      return StatefulBuilder(
        onDispose: () {
          for (var (_, ctr) in controllers) {
            ctr.dispose();
          }
          controllers.clear();
        },
        builder: (context, _) => AlertDialog(
          title: Text(
            tr('pages.setting.models.privacy_settings.text_2b560b3b'),
          ),
          content: SingleChildScrollView(
            child: Column(
              spacing: 8,
              mainAxisSize: .min,
              children: controllers
                  .map(
                    (i) => TextField(
                      controller: i.$2,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: tr(
                          'pages.setting.models.privacy_settings.labeltext_9acc59e6',
                          [i.$1.mid],
                        ),
                        labelStyle: theme.textTheme.titleMedium,
                        suffixIcon: IconButton(
                          onPressed: () =>
                              i.$2.text = ClientIds.generateBuvid(),
                          iconSize: 24,
                          tooltip: tr(
                            'pages.setting.models.privacy_settings.tooltip_75ca4f92',
                          ),
                          icon: const Icon(Icons.casino_outlined),
                        ),
                      ),
                      inputFormatters: filter,
                    ),
                  )
                  .toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => dismissRoute(context),
              child: Text(
                tr('pages.setting.models.privacy_settings.text_2cd0f3be'),
                style: TextStyle(color: theme.colorScheme.outline),
              ),
            ),
            TextButton(
              onPressed: () {
                dismissRoute(context);
                for (var (account, ctr) in controllers) {
                  if (ctr.text case final text when text.isNotEmpty) {
                    account.buvid = text;
                    accountRecords.persist(account);
                  }
                }
              },
              child: Text(
                tr('pages.setting.models.privacy_settings.text_fac2a67a'),
              ),
            ),
          ],
        ),
      );
    },
  );
}
