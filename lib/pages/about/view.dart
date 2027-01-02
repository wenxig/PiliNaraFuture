import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/build_config.dart';
import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/constants.dart';
import 'package:pilinarafuture/common/widgets/dialog/export_import.dart';
import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/domain/numbers.dart';
import 'package:pilinarafuture/features/accounts/application/actions.dart';
import 'package:pilinarafuture/features/accounts/data/records.dart';
import 'package:pilinarafuture/features/settings/presentation/import_preview.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/quick_nav/view.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/update.dart';
import 'package:pilinarafuture/utils/utils.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  final currentVersion =
      '${BuildConfig.versionName}+${BuildConfig.versionCode}';
  final cacheSize = signal('');

  late int _pressCount = 0;

  @override
  void initState() {
    super.initState();
    getCacheSize();
  }

  @override
  void dispose() {
    cacheSize.dispose();
    super.dispose();
  }

  void getCacheSize() {
    CacheManager.loadApplicationCache().then((res) {
      if (mounted) {
        cacheSize.value = res.formatSize;
      }
    });
  }

  void _showDialog() => showAppDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      constraints: Style.dialogFixedConstraints,
      content: TextField(
        autofocus: true,
        onSubmitted: (value) {
          dismissRoute(context);
          if (value.isNotEmpty) {
            nav.links.routeUrl(value);
          }
        },
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const style = TextStyle(fontSize: 15);
    final outline = theme.colorScheme.outline;
    final subTitleStyle = TextStyle(fontSize: 13, color: outline);
    final showAppBar = widget.showAppBar;
    final padding = MediaQuery.viewPaddingOf(context);
    return SimpleScaffold(
      appBar: showAppBar
          ? AppBar(title: Text(tr('pages.about.view.text_52d25a9e')))
          : null,
      body: ListView(
        padding: EdgeInsets.only(
          left: showAppBar ? padding.left : 0,
          right: showAppBar ? padding.right : 0,
          bottom: padding.bottom + 100,
        ),
        children: [
          PressTarget(
            onTap: () {
              if (++_pressCount == 5) {
                _pressCount = 0;
                _showDialog();
              }
            },
            onSecondaryTap: PlatformUtils.isDesktop ? _showDialog : null,
            child: Image.asset(
              width: 150,
              height: 150,
              excludeFromSemantics: true,
              cacheWidth: 150.cacheSize(context),
              Assets.logo,
            ),
          ),
          AppListTile(
            onTap: () => showQuickNav(context),
            leading: const Icon(Icons.apps_outlined),
            title: Text(tr('pages.about.view.text_89f51bb8')),
          ),
          AppListTile(
            title: Text(
              Constants.appName,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium!.copyWith(height: 2),
            ),
            subtitle: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  tr('pages.about.view.text_bf6d1492'),
                  style: TextStyle(color: outline),
                  semanticsLabel: tr('pages.about.view.text_3ae4e216'),
                ),
                Icon(
                  Icons.accessibility_new,
                  semanticLabel: tr('pages.about.view.semanticlabel_7b5a1947'),
                  size: 18,
                ),
              ],
            ),
          ),
          AppListTile(
            onTap: () => Update.checkUpdate(false),
            onLongPress: () => Utils.copyText(currentVersion),
            onSecondaryTap: PlatformUtils.isMobile
                ? null
                : () => Utils.copyText(currentVersion),
            title: Text(tr('pages.about.view.text_837bc957')),
            leading: const Icon(Icons.commit_outlined),
            trailing: Text(currentVersion, style: subTitleStyle),
          ),
          AppListTile(
            title: Text(
              tr('pages.about.view.text_f79cca92', [
                DateFormatUtils.format(
                  BuildConfig.buildTime,
                  format: DateFormatUtils.longFormatDs,
                ),
                BuildConfig.commitHash,
              ]),
              style: const TextStyle(fontSize: 14),
            ),
            leading: const Icon(Icons.info_outline),
            onTap: () => LinkOpener.open(
              '${Constants.sourceCodeUrl}/commit/${BuildConfig.commitHash}',
            ),
            onLongPress: () => Utils.copyText(BuildConfig.commitHash),
            onSecondaryTap: PlatformUtils.isMobile
                ? null
                : () => Utils.copyText(BuildConfig.commitHash),
          ),
          Divider(
            thickness: 1,
            height: 30,
            color: theme.colorScheme.outlineVariant,
          ),
          AppListTile(
            onTap: () => LinkOpener.open(Constants.sourceCodeUrl),
            leading: const Icon(Icons.code),
            title: Text(tr('pages.about.view.text_bc47da66')),
            subtitle: Text(Constants.sourceCodeUrl, style: subTitleStyle),
          ),
          AppListTile(
            onTap: () => LinkOpener.open(Constants.upstreamCodeUrl),
            leading: const Icon(Icons.code),
            title: Text(tr('pages.about.view.text_c600ca36')),
            subtitle: Text(Constants.upstreamCodeUrl, style: subTitleStyle),
          ),
          if (PlatformUtils.isAndroid)
            AppListTile(
              onTap: PiliAndroidHelper.openLinkVerifySettings,
              leading: const Icon(MdiIcons.linkBoxOutline),
              title: Text(tr('pages.about.view.text_84c6f3b6')),
              trailing: Icon(Icons.arrow_forward, size: 16, color: outline),
            ),
          AppListTile(
            onTap: () => LinkOpener.open('${Constants.sourceCodeUrl}/issues'),
            leading: const Icon(Icons.feedback_outlined),
            title: Text(tr('pages.about.view.text_55a2ce13')),
            trailing: Icon(Icons.arrow_forward, size: 16, color: outline),
          ),
          AppListTile(
            onTap: () => nav.open<void>(RouteId.logs),
            onLongPress: LoggerUtils.clearLogs,
            onSecondaryTap: PlatformUtils.isMobile
                ? null
                : LoggerUtils.clearLogs,
            leading: const Icon(Icons.bug_report_outlined),
            title: Text(tr('pages.about.view.text_7918957c')),
            subtitle: Text(
              tr('pages.about.view.text_ffe34632'),
              style: subTitleStyle,
            ),
            trailing: Icon(Icons.arrow_forward, size: 16, color: outline),
          ),
          AppListTile(
            onTap: () {
              if (cacheSize.value.isNotEmpty) {
                showConfirmDialog(
                  context: context,
                  title: Text(tr('pages.about.view.text_f56c6c82')),
                  content: Text(tr('pages.about.view.text_530526a1')),
                  onConfirm: () async {
                    SmartDialog.showLoading<void>(
                      msg: tr('pages.about.view.msg_a6853062'),
                    );
                    try {
                      await CacheManager.clearLibraryCache();
                      SmartDialog.showToast(
                        tr('pages.about.view.showtoast_e9658239'),
                      );
                    } catch (err) {
                      SmartDialog.showToast(err.toString());
                    } finally {
                      SmartDialog.dismiss<void>();
                    }
                    getCacheSize();
                  },
                );
              }
            },
            leading: const Icon(Icons.delete_outline),
            title: Text(tr('pages.about.view.text_9a816c65')),
            subtitle: SignalBuilder(
              builder: (_) => Text(
                tr('pages.about.view.text_e85f5b47', [cacheSize.value]),
                style: subTitleStyle,
              ),
            ),
          ),
          AppListTile(
            title: Text(tr('pages.about.view.text_cd19645c')),
            leading: const Icon(Icons.import_export_outlined),
            onTap: () => showImportExportDialog<Map<String, dynamic>>(
              context,
              title: tr('pages.about.view.title_80a7b4e2'),
              localFileName: () => 'account',
              onExport: () =>
                  Utils.jsonEncoder.convert(accountRecords.snapshot()),
              onImport: accountActions.importJsonAccount,
            ),
          ),
          AppListTile(
            title: Text(tr('pages.about.view.text_7e901a78')),
            dense: false,
            leading: const Icon(Icons.import_export_outlined),
            onTap: () => showImportExportDialog<Map<String, dynamic>>(
              context,
              title: tr('pages.about.view.title_df3d58c7'),
              localFileName: () => 'setting_${DeviceUtils.platformName}',
              onExport: appStorage.exportAllSettings,
              onImport: (map) => previewSettingsImport(context, map),
            ),
          ),
          AppListTile(
            title: Text(tr('pages.about.view.text_63f99739')),
            leading: const Icon(Icons.file_download_outlined),
            onTap: () => exportToLocalFile(
              onExport: appStorage.exportPiliPlusSettings,
              localFileName: () => 'piliplus_settings',
            ),
          ),
          AppListTile(
            title: Text(tr('pages.about.view.text_6152152b')),
            dense: false,
            leading: const Icon(Icons.archive_outlined),
            onTap: () => showDataImportExportDialog(context),
          ),
          AppListTile(
            title: Text(tr('pages.about.view.text_ff69241c')),
            leading: const Icon(Icons.settings_backup_restore_outlined),
            onTap: () => showAppDialog<void>(
              context: context,
              builder: (context) {
                return SimpleDialog(
                  clipBehavior: Clip.hardEdge,
                  title: Text(tr('pages.about.view.text_30f72124')),
                  children: [
                    DialogOption(
                      onPressed: () async {
                        dismissRoute(context);
                        await prefs.clearAll();
                        SmartDialog.showToast(
                          tr('pages.about.view.showtoast_37193e97'),
                        );
                      },
                      child: Text(
                        tr('pages.about.view.text_01c32d51'),
                        style: style,
                      ),
                    ),
                    DialogOption(
                      onPressed: () async {
                        dismissRoute(context);
                        await accountActions.clear();
                        await appStorage.clearData();
                        SmartDialog.showToast(
                          tr('pages.about.view.showtoast_37193e97'),
                        );
                      },
                      child: Text(
                        tr('pages.about.view.text_685faa06'),
                        style: style,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
