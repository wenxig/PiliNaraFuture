import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/multi_select_dialog.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/accounts/application/actions.dart';
import 'package:pilinarafuture/features/accounts/application/logout.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/http/login.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

Future<void> showAccountLogout(BuildContext context) async {
  final selected = await showAppDialog<Set<LoginAccount>>(
    context: context,
    builder: (_) => MultiSelectDialog<LoginAccount>(
      title: tr('pages.setting.view.title_0aa89bff'),
      initValues: const Iterable.empty(),
      values: {
        for (final account in accountRecords.values)
          account: account.mid.toString(),
      },
    ),
  );
  if (!context.mounted || selected == null || selected.isEmpty) return;
  final selection = LogoutSelection(
    selected,
    owns: accountRecords.owns,
    logout: LoginHttp.logout,
    remove: accountActions.deleteAll,
  );
  if (selection.remaining.isEmpty) return;
  await showAppDialog<void>(
    context: context,
    builder: (_) => LogoutConfirmation(selection: selection),
  );
}

class LogoutConfirmation extends StatefulWidget {
  const LogoutConfirmation({required this.selection, super.key});
  final LogoutSelection selection;
  @override
  State<LogoutConfirmation> createState() => _LogoutConfirmationState();
}

class _LogoutConfirmationState extends State<LogoutConfirmation> {
  bool _busy = false;
  String? _error;

  Future<void> _submit(bool remote) async {
    if (_busy) return;
    final count = widget.selection.remaining.length;
    setState(() {
      _busy = true;
      _error = null;
    });
    String? error;
    try {
      await widget.selection.submit(remote: remote);
      if (!mounted) return;
      final failed = widget.selection.remaining;
      if (failed.isNotEmpty) {
        error = failed.length == count
            ? tr('pages.setting.view.showtoast_ef2a8679')
            : tr('pages.setting.view.showtoast_4f7d6192', [
                failed.map((a) => a.mid).join(','),
              ]);
      }
    } catch (_) {
      error = tr('settings.error');
    }
    if (!mounted) return;
    if (error == null) {
      dismissRoute(context);
      return;
    }
    setState(() {
      _busy = false;
      _error = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(tr('pages.setting.view.text_f56c6c82')),
        scrollable: true,
        content: MotionSize(
          alignment: .topLeft,
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .stretch,
            spacing: 12,
            children: [
              Text(
                tr('pages.setting.view.text_d5f53350', [
                  widget.selection.remaining.map((i) => i.mid).join('\n'),
                ]),
              ),
              if (_busy) const LinearProgressIndicator(),
              if (_error case final message?)
                Semantics(
                  liveRegion: true,
                  child: Text(message, style: TextStyle(color: colors.error)),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _busy ? null : () => dismissRoute(context),
            child: Text(
              tr('pages.setting.view.text_fb6bf5ee'),
              style: TextStyle(color: colors.outline),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : () => _submit(false),
            child: Text(
              tr('pages.setting.view.text_d90a57bd'),
              style: TextStyle(color: colors.error),
            ),
          ),
          TextButton(
            onPressed: _busy ? null : () => _submit(true),
            child: Text(tr('pages.setting.view.text_36f33ada')),
          ),
        ],
      ),
    );
  }
}
