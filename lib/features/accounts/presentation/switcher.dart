import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/radio_widget.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/size.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/accounts/application/actions.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

Future<void> showAccountSwitcher(BuildContext parent) async {
  while (true) {
    if (!parent.mounted) return;
    final revision = activeAccounts.revision;
    final dialog = AccountSwitcher(
      current: activeAccounts.byUsage,
      options: {
        AnonymousAccount(): '0',
        for (final entry in accountRecords.snapshot().entries)
          entry.value: entry.key,
      },
    );
    final result = await showAppDialog<AccountChoice>(
      context: parent,
      builder: (_) => dialog,
    );
    switch (result) {
      case null:
        return;
      case LoginRequested():
        await nav.open<void>(RouteId.loginPage);
      case RolesChosen(:final changes):
        try {
          await accountActions.assign(changes, expectedRevision: revision);
        } on StaleAccountSelection {
          // A login, expiry or another window changed the choices while open.
          // Re-open with the actual roles instead of applying an obsolete draft.
          continue;
        } catch (_) {
          SmartDialog.showToast(tr('people.saveFailed'));
        }
        return;
    }
  }
}

sealed class AccountChoice {
  const AccountChoice();
}

final class LoginRequested extends AccountChoice {
  const LoginRequested();
}

final class RolesChosen extends AccountChoice {
  RolesChosen(Map<AccountType, Account> changes)
    : changes = Map.unmodifiable(changes);
  final Map<AccountType, Account> changes;
}

class AccountSwitcher extends StatefulWidget {
  const AccountSwitcher({
    super.key,
    required this.current,
    required this.options,
  });
  final List<Account> current;
  final Map<Account, String> options;
  @override
  State<AccountSwitcher> createState() => _SwitcherState();
}

class _SwitcherState extends State<AccountSwitcher> {
  late final _roles = List.of(widget.current);
  late bool _quick = _roles.every((e) => identical(e, _roles.first));

  void _select(Account? account, [AccountType? role]) {
    if (account == null) return;
    setState(() {
      if (role == null) {
        _roles.fillRange(0, _roles.length, account);
      } else {
        _roles[role.index] = account;
      }
    });
  }

  void _submit() {
    final changes = <AccountType, Account>{};
    for (final type in AccountType.values) {
      final account = _quick ? _roles.first : _roles[type.index];
      if (!identical(widget.current[type.index], account)) {
        changes[type] = account;
      }
    }
    finishRoute(context, RolesChosen(changes));
  }

  @override
  Widget build(BuildContext context) {
    final colors = ColorScheme.of(context);
    return AlertDialog(
      scrollable: true,
      title: Wrap(
        alignment: .spaceBetween,
        crossAxisAlignment: .start,
        children: [
          Text.rich(
            style: const TextStyle(height: 1.5),
            TextSpan(
              children: [
                TextSpan(text: tr('pages.login.controller.text_02f0fea7')),
                TextSpan(
                  text: tr('pages.login.controller.text_83005825'),
                  style: TextStyle(fontSize: 14, color: colors.outline),
                ),
              ],
            ),
          ),
          Wrap(
            children: [
              TextButton(
                style: TextButton.styleFrom(
                  visualDensity: .compact,
                  tapTargetSize: .shrinkWrap,
                ),
                onPressed: () => setState(() => _quick = !_quick),
                child: Text(
                  _quick
                      ? tr('pages.login.controller.text_ca3634c7')
                      : tr('pages.login.controller.text_db945cfe'),
                ),
              ),
              IconButton(
                visualDensity: .compact,
                tooltip: tr('pages.login.controller.tooltip_1e2df9c3'),
                onPressed: () => finishRoute(context, const LoginRequested()),
                iconSize: 18,
                icon: Icon(Icons.login_outlined, color: colors.secondary),
              ),
            ],
          ),
        ],
      ),
      titlePadding: const .only(left: 22, top: 16, right: 22, bottom: 3),
      contentPadding: const .symmetric(vertical: 5),
      actionsPadding: const .only(left: 16, right: 16, bottom: 10),
      content: MotionSize(
        alignment: .topCenter,
        child: _quick
            ? RadioGroup<Account>(
                groupValue: _roles.first,
                onChanged: _select,
                child: Column(
                  crossAxisAlignment: .start,
                  children: [
                    for (final entry in widget.options.entries)
                      RadioWidget<Account>(
                        value: entry.key,
                        title: entry.value,
                        mainAxisSize: .max,
                        padding: PlatformUtils.isDesktop
                            ? const .only(left: 12)
                            : const .only(left: 12, top: 2, bottom: 2),
                      ),
                  ],
                ),
              )
            : Column(
                crossAxisAlignment: .start,
                children: [
                  for (final role in AccountType.values)
                    RadioGroup<Account>(
                      groupValue: _roles[role.index],
                      onChanged: (v) => _select(v, role),
                      child: WrapRadioOptionsGroup<Account>(
                        groupTitle: role.title,
                        options: widget.options,
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => dismissRoute(context),
          child: Text(
            tr('pages.login.controller.text_2cd0f3be'),
            style: TextStyle(color: colors.outline),
          ),
        ),
        TextButton(
          onPressed: _submit,
          child: Text(tr('pages.login.controller.text_fac2a67a')),
        ),
      ],
    );
  }
}
