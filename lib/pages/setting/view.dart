import 'package:pilinarafuture/pages/setting/catalog.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/http/login.dart';
import 'package:pilinarafuture/models/common/setting_type.dart';
import 'package:pilinarafuture/pages/about/view.dart';
import 'package:pilinarafuture/pages/login/controller.dart';
import 'package:pilinarafuture/pages/setting/common_setting.dart';
import 'package:pilinarafuture/pages/setting/dynamics_setting.dart';
import 'package:pilinarafuture/pages/setting/reply_setting.dart';
import 'package:pilinarafuture/pages/setting/widgets/multi_select_dialog.dart';
import 'package:pilinarafuture/pages/webdav/view.dart';
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

class _SettingsModel {
  final SettingType type;
  final String? subtitle;
  final Icon icon;

  const _SettingsModel({required this.type, this.subtitle, required this.icon});
}

class SettingPage extends StatefulWidget {
  const SettingPage({super.key});

  @override
  State<SettingPage> createState() => _SettingPageState();
}

class _SettingPageState extends State<SettingPage> {
  late SettingType _type = .privacySetting;
  final RxBool _noAccount = Accounts.account.isEmpty.obs;
  late bool _isPortrait;
  late ThemeData theme;

  static final List<_SettingsModel> _items = [
    _SettingsModel(
      type: .privacySetting,
      subtitle: tr('pages.setting.view.subtitle_58f62cc4'),
      icon: Icon(Icons.privacy_tip_outlined),
    ),
    _SettingsModel(
      type: .recommendSetting,
      subtitle: tr('pages.setting.view.subtitle_edec1acc'),
      icon: Icon(Icons.explore_outlined),
    ),
    _SettingsModel(
      type: .dynamicsSetting,
      subtitle: tr('pages.setting.view.subtitle_d21fcd9c'),
      icon: Icon(CustomIcons.motion_photos_on_outlined),
    ),
    _SettingsModel(
      type: .videoSetting,
      subtitle: tr('pages.setting.view.subtitle_2872b780'),
      icon: Icon(Icons.video_settings_outlined),
    ),
    _SettingsModel(
      type: .playSetting,
      subtitle: tr('pages.setting.view.subtitle_b1620df9'),
      icon: Icon(Icons.touch_app_outlined),
    ),
    _SettingsModel(
      type: .dmSetting,
      subtitle: tr('pages.setting.view.subtitle_ddffd9ec'),
      icon: Icon(CustomIcons.dm_settings),
    ),
    _SettingsModel(
      type: .replySetting,
      subtitle: tr('pages.setting.view.subtitle_27b5e07c'),
      icon: Icon(Icons.comment_outlined),
    ),
    _SettingsModel(
      type: .styleSetting,
      subtitle: tr('pages.setting.view.subtitle_c8237883'),
      icon: Icon(Icons.style_outlined),
    ),
    _SettingsModel(
      type: .roamingSetting,
      subtitle: tr('pages.setting.view.subtitle_0e2ed0e9'),
      icon: Icon(Icons.public),
    ),
    _SettingsModel(
      type: .extraSetting,
      subtitle: tr('pages.setting.view.subtitle_bafd3b7e'),
      icon: Icon(Icons.extension_outlined),
    ),
    _SettingsModel(
      type: .webdavSetting,
      icon: Icon(MdiIcons.databaseCogOutline),
    ),
    _SettingsModel(type: .about, icon: Icon(Icons.info_outline)),
  ];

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
            : Text(_type.title),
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
                    child: switch (_type) {
                      .dynamicsSetting => const DynamicsSetting(
                        showAppBar: false,
                      ),
                      .replySetting => const ReplySetting(showAppBar: false),
                      .privacySetting ||
                      .recommendSetting ||
                      .videoSetting ||
                      .playSetting ||
                      .dmSetting ||
                      .styleSetting ||
                      .roamingSetting ||
                      .extraSetting => CommonSetting(
                        settingType: _type,
                        showAppBar: false,
                      ),
                      .webdavSetting => const WebDavSettingPage(
                        showAppBar: false,
                      ),
                      .about => const AboutPage(showAppBar: false),
                    },
                  ),
                ],
              ),
      ),
    );
  }

  @override
  void dispose() {
    _noAccount.close();
    super.dispose();
  }

  void _toPage(SettingType type) {
    if (_isPortrait) {
      nav.open(switch (type) {
        .privacySetting => RouteId.privacySetting,
        .recommendSetting => RouteId.recommendSetting,
        .dynamicsSetting => RouteId.dynamicsSetting,
        .videoSetting => RouteId.videoSetting,
        .playSetting => RouteId.playSetting,
        .dmSetting => RouteId.dmSetting,
        .replySetting => RouteId.replySetting,
        .styleSetting => RouteId.styleSetting,
        .roamingSetting => RouteId.roamingSetting,
        .extraSetting => RouteId.extraSetting,
        .webdavSetting => RouteId.webdavSetting,
        .about => RouteId.about,
      });
    } else {
      _type = type;
      setState(() {});
    }
  }

  Color? _getTileColor(ThemeData theme, SettingType type) {
    if (_isPortrait) {
      return null;
    } else {
      return type == _type ? theme.colorScheme.onInverseSurface : null;
    }
  }

  Widget _buildList(ThemeData theme) {
    final padding = MediaQuery.viewPaddingOf(context);
    TextStyle titleStyle = theme.textTheme.titleMedium!;
    TextStyle subTitleStyle = theme.textTheme.labelMedium!.copyWith(
      color: theme.colorScheme.outline,
    );
    return ListView(
      padding: EdgeInsets.only(bottom: padding.bottom + 100),
      children: [
        _buildSearchItem(theme),
        ListTile(
          leading: const Icon(Icons.account_tree_outlined),
          title: Text(tr('settings.all')),
          onTap: () => Get.to(() => const CatalogPage()),
        ),
        ..._items
            .take(_items.length - 1)
            .map(
              (item) => ListTile(
                tileColor: _getTileColor(theme, item.type),
                onTap: () => _toPage(item.type),
                leading: item.icon,
                title: Text(item.type.title, style: titleStyle),
                subtitle: item.subtitle == null
                    ? null
                    : Text(item.subtitle!, style: subTitleStyle),
              ),
            ),
        ListTile(
          onTap: () => LoginPageController.switchAccountDialog(context),
          leading: const Icon(Icons.switch_account_outlined),
          title: Text(
            tr('pages.setting.view.text_e0351ba2'),
            style: titleStyle,
          ),
        ),
        Obx(
          () => _noAccount.value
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
          tileColor: _getTileColor(theme, _items.last.type),
          onTap: () => _toPage(_items.last.type),
          leading: _items.last.icon,
          title: Text(_items.last.type.title, style: titleStyle),
        ),
      ],
    );
  }

  Future<void> _removeAccounts(Set<LoginAccount> accounts) async {
    await Accounts.deleteAll(accounts);
    if (mounted) _noAccount.value = Accounts.account.isEmpty;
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
    final result = await showDialog<Set<LoginAccount>>(
      context: context,
      builder: (context) => MultiSelectDialog<LoginAccount>(
        title: tr('pages.setting.view.title_0aa89bff'),
        initValues: const Iterable.empty(),
        values: {for (final i in Accounts.account.values) i: i.mid.toString()},
      ),
    );
    if (!context.mounted || result == null || result.isEmpty) return;

    showDialog(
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
              onPressed: Get.back,
              child: Text(
                tr('pages.setting.view.text_fb6bf5ee'),
                style: TextStyle(color: theme.colorScheme.outline),
              ),
            ),
            TextButton(
              onPressed: () {
                Get.back();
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
                  Get.back();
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
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(size: 18, applyTextScaling: true, Icons.search),
                Text(
                  tr('pages.setting.view.text_bc562a34'),
                  style: TextStyle(height: 1),
                  strutStyle: StrutStyle(height: 1, leading: 0),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
