import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/web_theme.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';

const _reason = [
  'common.widgets.dialog.report_member.reason_6eb1debd',
  'common.widgets.dialog.report_member.reason_235ad286',
  'common.widgets.dialog.report_member.reason_c81234e5',
];

const _reasonV2 = [
  'common.widgets.dialog.report_member.reasonv2_0dfe43de',
  'common.widgets.dialog.report_member.reasonv2_5a737b46',
  'common.widgets.dialog.report_member.reasonv2_71da7da4',
  'common.widgets.dialog.report_member.reasonv2_8cb6b21c',
  'common.widgets.dialog.report_member.reasonv2_b7a94e13',
  'common.widgets.dialog.report_member.reasonv2_896710a7',
];

typedef MemberReportReasons = ({String categories, int? detail});

Future<void> showMemberReportDialog(
  BuildContext context, {
  required Object? name,
  required Object mid,
}) async {
  final owner = activeAccounts.captureMain();
  final reasons = await chooseMemberReport(context, name: name, mid: mid);
  if (reasons == null || !context.mounted) return;
  if (!owner.current) {
    SmartDialog.showToast(tr('report.accountChanged'));
    return;
  }
  final result = await MemberHttp.reportMember(
    mid,
    reason: reasons.categories,
    reasonV2: reasons.detail,
  );
  if (!owner.current ||
      !context.mounted ||
      result is Failure && result.kind == FailureKind.cancelled) {
    return;
  }
  SmartDialog.showToast(
    result.isSuccess
        ? tr('http.member.showtoast_8927af8e')
        : tr('http.member.showtoast_c34b8396'),
  );
}

/// Values are the same one-based service codes in every locale. The web
/// report and the in-app form both retain their existing entry points.
Future<MemberReportReasons?> chooseMemberReport(
  BuildContext context, {
  required Object? name,
  required Object mid,
}) {
  final reason = <int>{};
  int? detail;
  return showAppDialog<MemberReportReasons>(
    context: context,
    builder: (_) => StatefulBuilder(
      builder: (context, update) {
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
                onPressed: () => nav.open<void>(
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
                for (final (index, label) in _reason.indexed)
                  CheckboxListTile(
                    dense: true,
                    visualDensity: VisualDensity.compact,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      tr(label),
                      style: const TextStyle(fontSize: 14),
                    ),
                    value: reason.contains(index + 1),
                    onChanged: (selected) => update(() {
                      if (selected == true) {
                        reason.add(index + 1);
                      } else {
                        reason.remove(index + 1);
                      }
                    }),
                  ),
                Padding(
                  padding: const .only(left: 18),
                  child: Text(
                    tr('common.widgets.dialog.report_member.text_264258d2'),
                  ),
                ),
                RadioGroup<int>(
                  groupValue: detail,
                  onChanged: (value) => update(() => detail = value),
                  child: Column(
                    children: [
                      for (final (index, label) in _reasonV2.indexed)
                        RadioListTile<int>(
                          value: index + 1,
                          toggleable: true,
                          visualDensity: VisualDensity.compact,
                          dense: true,
                          title: Text(
                            tr(label),
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => dismissRoute(context),
              child: Text(
                tr('common.widgets.dialog.report_member.text_2cd0f3be'),
                style: TextStyle(color: theme.colorScheme.outline),
              ),
            ),
            TextButton(
              onPressed: () {
                if (reason.isEmpty) {
                  SmartDialog.showToast(
                    tr(
                      'common.widgets.dialog.report_member.showtoast_3d81948e',
                    ),
                  );
                } else {
                  finishRoute<MemberReportReasons>(
                    context,
                    (categories: reason.join(','), detail: detail),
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
    ),
  );
}
