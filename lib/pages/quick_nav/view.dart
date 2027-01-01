import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/export_import.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/features/search/data/history.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/default_settings.dart';

void showQuickNav(BuildContext context) {
  showAppSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
    ),
    builder: (_) => const QuickNavSheet(),
  );
}

class QuickNavSheet extends StatelessWidget {
  const QuickNavSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final outline = theme.colorScheme.outline;
    final subTitleStyle = TextStyle(fontSize: 13, color: outline);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      child: SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
            children: [
              const SizedBox(height: 8),
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: outline.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  tr('pages.quick_nav.view.text_89f51bb8'),
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    AppListTile(
                      title: Text(tr('pages.quick_nav.view.text_909e8068')),
                      leading: const Icon(Icons.history_outlined),
                      subtitle: Text(
                        tr('pages.quick_nav.view.text_2c468a8b'),
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () => showImportExportDialog<dynamic>(
                        context,
                        title: tr('pages.quick_nav.view.title_72c1c6e2'),
                        localFileName: () => 'search_history',
                        onExport: searchHistory.exportArchive,
                        onImport: searchHistory.restore,
                      ),
                    ),
                    AppListTile(
                      title: Text(tr('pages.quick_nav.view.text_d44830a8')),
                      leading: const Icon(Icons.smart_display_outlined),
                      subtitle: Text(
                        tr('pages.quick_nav.view.text_e5f5e22a'),
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () => nav.open<void>(RouteId.shorts),
                    ),
                    AppListTile(
                      title: Text(tr('pages.quick_nav.view.text_b8109e80')),
                      leading: const Icon(Icons.cloud_upload_outlined),
                      subtitle: Text(
                        tr('pages.quick_nav.view.text_0905b679'),
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () => nav.open<void>(RouteId.upload),
                    ),
                    AppListTile(
                      title: Text(tr('pages.quick_nav.view.text_3a161c6a')),
                      leading: const Icon(Icons.extension_outlined),
                      subtitle: Text(
                        tr('pages.quick_nav.view.text_cf912b06'),
                        style: const TextStyle(fontSize: 12),
                      ),
                      onTap: () => nav.open<void>(RouteId.customRules),
                    ),
                    AppListTile(
                      onTap: () => nav.open<void>(RouteId.dualFont),
                      leading: const Icon(Icons.translate_outlined),
                      title: Text(tr('pages.quick_nav.view.text_29b95390')),
                      subtitle: Text(
                        tr('pages.quick_nav.view.text_09c27c8e'),
                        style: subTitleStyle,
                      ),
                      trailing: Icon(
                        Icons.arrow_forward,
                        size: 16,
                        color: outline,
                      ),
                    ),
                    AppListTile(
                      onTap: () async {
                        if (!await showConfirmDialog(
                          context: context,
                          title: Text(tr('pages.quick_nav.view.text_7d93575e')),
                          content: Text(
                            tr('pages.quick_nav.view.text_aabe45f6'),
                          ),
                        )) {
                          return;
                        }
                        try {
                          await DefaultSettings.apply();
                          SmartDialog.showToast(
                            tr('pages.quick_nav.view.showtoast_879ec63f'),
                          );
                        } catch (e) {
                          SmartDialog.showToast(
                            tr('pages.quick_nav.view.showtoast_c1f9e9fc', [e]),
                          );
                        }
                      },
                      leading: const Icon(
                        Icons.settings_backup_restore_outlined,
                      ),
                      title: Text(tr('pages.quick_nav.view.text_7d93575e')),
                      subtitle: Text(
                        tr('pages.quick_nav.view.text_25803499'),
                        style: subTitleStyle,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
