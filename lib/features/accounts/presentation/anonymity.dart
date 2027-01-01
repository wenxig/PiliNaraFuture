import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/accounts/application/actions.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

void toggleAnonymity() {
  if (accountRecords.isEmpty) {
    SmartDialog.showToast(tr('pages.mine.controller.showtoast_48144f96'));
    return;
  }
  if (!activeAccounts.anonymity.value) {
    activeAccounts.apply({
      AccountType.heartbeat: AnonymousAccount(),
    }, hasLogin: true);
    final revision = activeAccounts.revision;
    SmartDialog.dismiss<void>();
    SmartDialog.show<bool>(
      clickMaskDismiss: false,
      usePenetrate: true,
      displayTime: const Duration(seconds: 2),
      alignment: Alignment.bottomCenter,
      builder: (context) {
        final theme = Theme.of(context);
        final style = TextStyle(
          color: theme.colorScheme.onSecondaryContainer,
        );
        return ColoredBox(
          color: theme.colorScheme.secondaryContainer,
          child: Padding(
            padding: EdgeInsets.only(
              top: 15,
              left: 20,
              right: 20,
              bottom: MediaQuery.viewPaddingOf(context).bottom + 15,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    const Icon(MdiIcons.incognito, size: 20),
                    const SizedBox(width: 10),
                    Text(
                      tr('pages.mine.controller.text_33dd27ca'),
                      style: theme.textTheme.titleMedium,
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  tr('pages.mine.controller.text_813b593e'),
                  style: theme.textTheme.bodySmall,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    TextButton(
                      onPressed: () {
                        SmartDialog.dismiss(result: true);
                        SmartDialog.showToast(
                          tr('pages.mine.controller.showtoast_ba82fb00'),
                        );
                      },
                      child: Text(
                        tr('pages.mine.controller.text_7d8c1e23'),
                        style: style,
                      ),
                    ),
                    const SizedBox(width: 10),
                    TextButton(
                      onPressed: () {
                        SmartDialog.dismiss<void>();
                        SmartDialog.showToast(
                          tr('pages.mine.controller.showtoast_c3e4da50'),
                        );
                      },
                      child: Text(
                        tr('pages.mine.controller.text_e2a3539c'),
                        style: style,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ).then((res) {
      if (res == true && revision == activeAccounts.revision) {
        accountActions.assign({AccountType.heartbeat: AnonymousAccount()});
      }
    });
  } else {
    accountActions.assign({AccountType.heartbeat: activeAccounts.main});
    SmartDialog.dismiss(result: false);
    SmartDialog.show<void>(
      clickMaskDismiss: false,
      usePenetrate: true,
      displayTime: const Duration(seconds: 1),
      alignment: Alignment.bottomCenter,
      builder: (context) {
        final theme = Theme.of(context);
        return ColoredBox(
          color: theme.colorScheme.secondaryContainer,
          child: Padding(
            padding: EdgeInsets.only(
              top: 15,
              left: 20,
              right: 20,
              bottom: MediaQuery.viewPaddingOf(context).bottom + 15,
            ),
            child: Row(
              children: [
                const Icon(MdiIcons.incognitoOff, size: 20),
                const SizedBox(width: 10),
                Text(
                  tr('pages.mine.controller.text_27ee00c6'),
                  style: theme.textTheme.titleMedium,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
