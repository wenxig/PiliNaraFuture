import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/features/accounts/presentation/logout.dart';
import 'package:pilinarafuture/features/accounts/presentation/switcher.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/catalog_index.dart';
import 'package:pilinarafuture/settings/settings.dart';

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  Node _type = categories.first;
  late final _presence = accountRecords.watchPresence();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return LayoutBuilder(
      builder: (context, box) {
        // Keep the two panes on wide landscape windows. Split-screen phones
        // and very large fonts need a readable category pane and editor.
        final split =
            box.maxWidth > box.maxHeight &&
            box.maxWidth >= 360 + MediaQuery.textScalerOf(context).scale(240);
        final list = _buildList(theme, split);
        return SimpleScaffold(
          appBar: AppBar(
            title: EntryFade(
              key: ValueKey(split ? _type.id : 'settings'),
              child: Text(
                tr(split ? _type.title : 'pages.setting.view.text_df3d58c7'),
              ),
            ),
          ),
          body: ViewSafeArea(
            child: split
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 4, child: list),
                      VerticalDivider(
                        width: 1,
                        color: theme.colorScheme.outline.withValues(alpha: .1),
                      ),
                      Expanded(
                        flex: 6,
                        child: EntryFade(
                          key: ValueKey(_type.id),
                          child: CatalogPage(group: _type, embedded: true),
                        ),
                      ),
                    ],
                  )
                : list,
          ),
        );
      },
    );
  }

  void _toPage(Node type, bool split) {
    if (!split) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => CatalogPage(group: type)));
    } else if (type != _type) {
      setState(() => _type = type);
    }
  }

  Widget _buildList(ThemeData theme, bool split) {
    final padding = MediaQuery.viewPaddingOf(context);
    final titleStyle = theme.textTheme.titleMedium!;
    return ListView(
      padding: EdgeInsets.only(bottom: padding.bottom + 100),
      children: [
        _buildSearchItem(theme),
        for (final node in categories.where(visibleSetting))
          AppListTile(
            tileColor: split && node == _type
                ? theme.colorScheme.onInverseSurface
                : null,
            leading: Icon(node.icon),
            title: Text(tr(node.title), style: titleStyle),
            subtitle: Text(
              node.children
                  .where(visibleSetting)
                  .take(3)
                  .map((child) => tr(child.title))
                  .join(' · '),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => _toPage(node, split),
          ),
        AppListTile(
          onTap: () => showAccountSwitcher(context),
          leading: const Icon(Icons.switch_account_outlined),
          title: Text(
            tr('pages.setting.view.text_e0351ba2'),
            style: titleStyle,
          ),
        ),
        StreamBuilder(
          stream: _presence,
          initialData: accountRecords.isNotEmpty,
          builder: (_, snapshot) => ListMorph(
            open: snapshot.data == true,
            child: AppListTile(
              leading: const Icon(Icons.logout_outlined),
              onTap: () => showAccountLogout(context),
              title: Text(
                tr('pages.setting.view.text_3ab8cc15'),
                style: titleStyle,
              ),
            ),
          ),
        ),
        AppListTile(
          leading: const Icon(Icons.info_outline),
          title: Text(tr('models.settingType.about')),
          onTap: () => nav.open<void>(RouteId.about),
        ),
      ],
    );
  }

  Widget _buildSearchItem(ThemeData theme) => Padding(
    padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
    child: Material(
      color: theme.colorScheme.onInverseSurface,
      borderRadius: const BorderRadius.all(Radius.circular(50)),
      child: InkWell(
        onTap: () => nav.open<void>(RouteId.settingsSearch),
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
