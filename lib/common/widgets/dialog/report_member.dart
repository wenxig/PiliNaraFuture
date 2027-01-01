import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/web_theme.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';

final _reason = [
  tr('common.widgets.dialog.report_member.reason_6eb1debd'),
  tr('common.widgets.dialog.report_member.reason_235ad286'),
  tr('common.widgets.dialog.report_member.reason_c81234e5'),
];

final _reasonV2 = [
  tr('common.widgets.dialog.report_member.reasonv2_0dfe43de'),
  tr('common.widgets.dialog.report_member.reasonv2_5a737b46'),
  tr('common.widgets.dialog.report_member.reasonv2_71da7da4'),
  tr('common.widgets.dialog.report_member.reasonv2_8cb6b21c'),
  tr('common.widgets.dialog.report_member.reasonv2_b7a94e13'),
  tr('common.widgets.dialog.report_member.reasonv2_896710a7'),
];

Future<void> showMemberReportDialog(
  BuildContext context, {
  required Object? name,
  required Object mid,
}) {
  final Set<int> reason = {};
  int? reasonV2;

  return showAppDialog(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      return AlertDialog(
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        titleTextStyle: theme.textTheme.bodyMedium,
        title: Row(
          crossAxisAlignment: .start,
          children: [
            Expanded(
              child: Column(
                spacing: 4,
                crossAxisAlignment: .start,
                children: [
                  Text(
                    tr('common.widgets.dialog.report_member.text_be40e83b', [
                      name,
                    ]),
                    style: const TextStyle(fontSize: 18),
                  ),
                  Text(
                    tr('common.widgets.dialog.report_member.text_fff0106a', [
                      mid,
                    ]),
                  ),
                ],
              ),
            ),
            iconButton(
              iconSize: 21,
              tooltip: tr(
                'common.widgets.dialog.report_member.tooltip_9451f9fa',
              ),
              onPressed: () => nav.open(
                RouteId.webview,
                parameters: {
                  'url':
                      'https://account.bilibili.com/h5/account-h5/gr/report?navhide=1&targetmid=$mid&${webThemeQuery(theme.isDark)}',
                },
              ),
              icon: const Icon(MdiIcons.web),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Padding(
                padding: const .only(left: 18),
                child: Text(
                  tr('common.widgets.dialog.report_member.text_9714cb4a'),
                ),
              ),
              ...List.generate(
                3,
                (index) => Builder(
                  builder: (context) {
                    final checked = reason.contains(index + 1);
                    return ListTile(
                      dense: true,
                      minTileHeight: 40,
                      onTap: () {
                        if (!checked) {
                          reason.add(index + 1);
                        } else {
                          reason.remove(index + 1);
                        }
                        (context as Element).markNeedsBuild();
                      },
                      title: Row(
                        spacing: 8,
                        children: [
                          checked
                              ? Icon(
                                  size: 22,
                                  Icons.check_box,
                                  color: theme.colorScheme.primary,
                                )
                              : Icon(
                                  size: 22,
                                  Icons.check_box_outline_blank,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                          Expanded(
                            child: Text(
                              _reason[index],
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const .only(left: 18),
                child: Text(
                  tr('common.widgets.dialog.report_member.text_264258d2'),
                ),
              ),
              Builder(
                builder: (context) => Column(
                  crossAxisAlignment: .start,
                  children: List.generate(_reasonV2.length, (index) {
                    final checked = index == reasonV2;
                    return ListTile(
                      dense: true,
                      minTileHeight: 40,
                      onTap: () {
                        if (checked) {
                          reasonV2 = null;
                        } else {
                          reasonV2 = index;
                        }
                        (context as Element).markNeedsBuild();
                      },
                      title: Row(
                        spacing: 8,
                        children: [
                          checked
                              ? Icon(
                                  size: 22,
                                  Icons.radio_button_checked,
                                  color: theme.colorScheme.primary,
                                )
                              : Icon(
                                  size: 22,
                                  Icons.radio_button_off,
                                  color: theme.colorScheme.onSurfaceVariant,
                                ),
                          Expanded(
                            child: Text(
                              _reasonV2[index],
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => finishRoute(context),
            child: Text(
              tr('common.widgets.dialog.report_member.text_2cd0f3be'),
              style: TextStyle(color: theme.colorScheme.outline),
            ),
          ),
          TextButton(
            onPressed: () async {
              if (reason.isEmpty) {
                SmartDialog.showToast(
                  tr('common.widgets.dialog.report_member.showtoast_3d81948e'),
                );
              } else {
                finishRoute(context);
                final result = await MemberHttp.reportMember(
                  mid,
                  reason: reason.join(','),
                  reasonV2: reasonV2 != null ? reasonV2! + 1 : null,
                );
                if (result case Failure(kind: FailureKind.cancelled)) return;
                SmartDialog.showToast(
                  result.isSuccess
                      ? tr('http.member.showtoast_8927af8e')
                      : tr('http.member.showtoast_c34b8396'),
                );
              }
            },
            child: Text(
              tr('common.widgets.dialog.report_member.text_fac2a67a'),
            ),
          ),
        ],
      );
    },
  );
}
