import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;
import 'package:signals_core/signals_core.dart' show signal;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/features/accounts/application/actions.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/features/accounts/presentation/switcher.dart';
import 'package:pilinarafuture/http/login.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/pages/setting/widgets/multi_select_dialog.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/utils.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  Node _type = categories.first;
  final _noAccount = signal(accountRecords.isEmpty);
  late bool _isPortrait;
  late ThemeData theme;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
    _isPortrait = (MediaQuery.orientationOf(context) == Orientation.portrait);
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      appBar: AppBar(
        title: _isPortrait
            ? Text(tr('pages.setting.view.text_df3d58c7'))
            : Text(tr(_type.title)),
      ),
      body: ViewSafeArea(
        child: _isPortrait
            ? _buildList(theme)
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 4, child: _buildList(theme)),
                  VerticalDivider(
                    width: 1,
                    color: theme.colorScheme.outline.withValues(alpha: 0.1),
                  ),
                  Expanded(
                    flex: 6,
                    child: CatalogPage(
                      key: ValueKey(_type.id),
                      group: _type,
                      embedded: true,
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  @override
  void dispose() {
    _noAccount.dispose();
    super.dispose();
  }

  void _toPage(Node type) {
    if (_isPortrait) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => CatalogPage(group: type)));
    } else {
      setState(() => _type = type);
    }
  }

  Widget _buildList(ThemeData theme) {
    final padding = MediaQuery.viewPaddingOf(context);
    TextStyle titleStyle = theme.textTheme.titleMedium!;
    return ListView(
      padding: EdgeInsets.only(bottom: padding.bottom + 100),
      children: [
        _buildSearchItem(theme),
        for (final node in categories)
          ListTile(
            tileColor: !_isPortrait && node == _type
                ? theme.colorScheme.onInverseSurface
                : null,
            leading: Icon(node.icon),
            title: Text(tr(node.title), style: titleStyle),
            subtitle: Text(
              node.children.take(3).map((child) => tr(child.title)).join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => _toPage(node),
          ),
        ListTile(
          onTap: () => showAccountSwitcher(context),
          leading: const Icon(Icons.switch_account_outlined),
          title: Text(
            tr('pages.setting.view.text_e0351ba2'),
            style: titleStyle,
          ),
        ),
        SignalBuilder(
          builder: (_) => _noAccount.value
              ? const SizedBox.shrink()
              : ListTile(
                  leading: const Icon(Icons.logout_outlined),
                  onTap: () => _logoutDialog(context),
                  title: Text(
                    tr('pages.setting.view.text_3ab8cc15'),
                    style: titleStyle,
                  ),
                ),
        ),
        ListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(tr('models.settingType.about')),
          onTap: () => nav.open(RouteId.about),
        ),
      ],
    );
  }

  Future<void> _removeAccounts(Set<LoginAccount> accounts) async {
    await accountActions.deleteAll(accounts);
    if (mounted) _noAccount.value = accountRecords.isEmpty;
  }

  static Future<LoginAccount?> _logoutWrapper(LoginAccount account) async {
    try {
      final res = await LoginHttp.logout(account);
      return res.isSuccess ? account : null;
    } catch (e, s) {
      Utils.reportError(e, s);
      return null;
    }
  }

  Future<void> _logoutDialog(BuildContext context) async {
    final result = await showAppDialog<Set<LoginAccount>>(
      context: context,
      builder: (context) => MultiSelectDialog<LoginAccount>(
        title: tr('pages.setting.view.title_0aa89bff'),
        initValues: const Iterable.empty(),
        values: {for (final i in accountRecords.values) i: i.mid.toString()},
      ),
    );
    if (!context.mounted || result == null || result.isEmpty) return;

    showAppDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(tr('pages.setting.view.text_f56c6c82')),
          content: Text(
            tr('pages.setting.view.text_d5f53350', [
              result.map((i) => i.mid).join('\n'),
            ]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                tr('pages.setting.view.text_fb6bf5ee'),
                style: TextStyle(color: theme.colorScheme.outline),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _removeAccounts(result);
              },
              child: Text(
                tr('pages.setting.view.text_d90a57bd'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
            TextButton(
              onPressed: () async {
                SmartDialog.showLoading();
                final res = await Future.wait(result.map(_logoutWrapper));
                SmartDialog.dismiss();
                final logoutAccounts = res.nonNulls.toSet();
                if (logoutAccounts.isEmpty) {
                  SmartDialog.showToast(
                    tr('pages.setting.view.showtoast_ef2a8679'),
                  );
                } else {
                  if (context.mounted) Navigator.pop(context);
                  _removeAccounts(logoutAccounts);
                  if (logoutAccounts.length != result.length) {
                    result.removeWhere(logoutAccounts.contains);
                    SmartDialog.showToast(
                      tr('pages.setting.view.showtoast_4f7d6192', [
                        result.map((i) => i.mid).join(","),
                      ]),
                    );
                  }
                }
              },
              child: Text(tr('pages.setting.view.text_36f33ada')),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchItem(ThemeData theme) => Padding(
    padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
    child: Material(
      color: theme.colorScheme.onInverseSurface,
      borderRadius: const BorderRadius.all(Radius.circular(50)),
      child: InkWell(
        onTap: () => nav.open(RouteId.settingsSearch),
        borderRadius: const BorderRadius.all(Radius.circular(50)),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(size: 18, applyTextScaling: true, Icons.search),
                Text(
                  tr('pages.setting.view.text_bc562a34'),
                  style: const TextStyle(height: 1),
                  strutStyle: const StrutStyle(height: 1, leading: 0),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
