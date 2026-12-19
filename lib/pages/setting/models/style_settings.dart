import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/pages/article/widgets/reading_settings.dart';
import 'package:pilinarafuture/pages/article/listen/settings_view.dart';

import 'dart:io';
import 'dart:math' as math;

import 'package:pilinarafuture/common/widgets/color_palette.dart';
import 'package:pilinarafuture/common/widgets/custom_toast.dart';
import 'package:pilinarafuture/common/widgets/dialog/dialog.dart';
import 'package:pilinarafuture/common/widgets/emote_tooltip.dart'
    show enableEmoteTooltip;
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scale_app.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show kSpringDescription;
import 'package:pilinarafuture/common/widgets/stateful_builder.dart';
import 'package:pilinarafuture/models/common/bar_hide_type.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamic_badge_mode.dart';
import 'package:pilinarafuture/models/common/dynamic/up_panel_position.dart';
import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/models/common/member/tab_type.dart';
import 'package:pilinarafuture/models/common/mine_tab_type.dart';
import 'package:pilinarafuture/models/common/msg/msg_unread_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/models/common/theme/theme_color_type.dart';
import 'package:pilinarafuture/models/common/theme/theme_type.dart';
import 'package:pilinarafuture/pages/main/controller.dart';
import 'package:pilinarafuture/pages/mine/controller.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/slide_color_picker.dart';
import 'package:pilinarafuture/pages/setting/widgets/dual_slider_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/multi_select_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/ordered_multi_select_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/select_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/slider_dialog.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/fullscreen.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/global_data.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/theme_utils.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide StatefulBuilder;
import 'package:path/path.dart' as path;

List<SettingsModel> get styleSettings => [
  NormalModel(
    title: tr('pages.setting.models.style_settings.title_b3659f2c'),
    leading: Icon(Icons.article_outlined),
    onTap: _showReadingSettings,
  ),
  NormalModel(
    title: tr('pages.setting.models.style_settings.title_bf87751e'),
    leading: const Icon(Icons.record_voice_over_outlined),
    onTap: (context, setState) => showArticleSpeechSettings(context),
  ),

  if (PlatformUtils.isDesktop) ...[
    SwitchModel(
      title: tr('pages.setting.models.style_settings.title_77cf06ba'),
      leading: Icon(Icons.window),
      setKey: SettingBoxKey.showWindowTitleBar,
      defaultVal: true,
      needReboot: true,
    ),
    SwitchModel(
      title: tr('pages.setting.models.style_settings.title_7cab5f0b'),
      leading: Icon(Icons.donut_large_rounded),
      setKey: SettingBoxKey.showTrayIcon,
      defaultVal: true,
      needReboot: true,
    ),
  ],
  if (PlatformUtils.isLinux) _useSSDModel(),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_e512c25c'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_82c184f8'),
    leading: const Icon(Icons.phonelink_outlined),
    setKey: SettingBoxKey.horizontalScreen,
    defaultVal: Pref.horizontalScreen,
    onChanged: _onHorizontalScreenChanged,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_c9ad0068'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_5cbbe9c2'),
    leading: Icon(Icons.chrome_reader_mode_outlined),
    setKey: SettingBoxKey.useSideBar,
    defaultVal: false,
    needReboot: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_1bb6c46a'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_93755a21'),
    leading: const Icon(Icons.call_to_action_outlined),
    setKey: 'alwaysBottomNav',
    defaultVal: false,
    onChanged: _onNavLayoutChanged,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_3c9aede0'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_61fa0ba9'),
    leading: const Icon(Icons.vertical_split_outlined),
    setKey: SettingBoxKey.autoSideBar,
    defaultVal: false,
    onTap: _showSideBarThresholdDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_ce5f4608'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_ed47c135'),
    leading: Icon(Icons.label_off_outlined),
    setKey: SettingBoxKey.hideSideBarLabel,
    defaultVal: false,
    needReboot: true,
  ),
  NormalModel(
    title: tr('pages.setting.models.style_settings.title_5b6aa682'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_8ca15eee'),
    leading: const Icon(Icons.text_fields),
    onTap: (context, setState) => nav.open(RouteId.fontSetting),
  ),
  NormalModel(
    title: tr('pages.setting.models.style_settings.title_3a3ebd8a'),
    getSubtitle: () => tr(
      'pages.setting.models.style_settings.getsubtitle_689c2d1d',
      [Pref.uiScale.toStringAsFixed(2)],
    ),
    leading: const Icon(Icons.zoom_in_outlined),
    onTap: _showUiScaleDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_db392d70'),
    leading: Icon(Icons.home_outlined),
    setKey: SettingBoxKey.mainTabBarView,
    defaultVal: true,
    needReboot: true,
  ),
  if (PlatformUtils.isDesktop)
    SwitchModel(
      title: tr('pages.setting.models.style_settings.title_23cac7c4'),
      leading: Icon(Icons.refresh),
      setKey: SettingBoxKey.showRefreshFAB,
      defaultVal: true,
      needReboot: true,
    ),
  NormalModel(
    title: tr('pages.setting.models.style_settings.title_27fdbda5'),
    leading: const Icon(Icons.animation),
    getSubtitle: () => tr(
      'pages.setting.models.style_settings.getsubtitle_4c0a929b',
      [Pref.pageTransition.name],
    ),
    onTap: _showTransitionDialog,
  ),
  if (PlatformUtils.isIOS || PlatformUtils.isMacOS)
    SwitchModel(
      title: tr('pages.setting.models.style_settings.title_ff6c9d90'),
      subtitle: tr('pages.setting.models.style_settings.subtitle_53fd3d8d'),
      leading: const Icon(Icons.swipe_right_alt_outlined),
      setKey: 'enableSwipeBack',
      defaultVal: true,
      onChanged: _onSwipeBackChanged,
    ),
  if (PlatformUtils.isAndroid)
    SwitchModel(
      title: tr('pages.setting.models.style_settings.title_f652b59e'),
      subtitle: tr('pages.setting.models.style_settings.subtitle_f50e9714'),
      leading: Icon(Icons.swipe_left_outlined),
      setKey: SettingBoxKey.enablePredictiveBack,
      defaultVal: true,
      needReboot: true,
    ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_1e10faa5'),
    leading: Icon(Icons.auto_fix_high),
    setKey: SettingBoxKey.optTabletNav,
    defaultVal: true,
    needReboot: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_a819261c'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_6e56d5d1'),
    leading: Icon(Icons.design_services_outlined),
    setKey: SettingBoxKey.enableMYBar,
    defaultVal: false,
    onChanged: _onNavLayoutChanged,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_46e70756'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_f58c471c'),
    leading: Icon(Icons.gradient_outlined),
    setKey: SettingBoxKey.enableGradientBg,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_5d4ac4d1'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_7eb73598'),
    leading: Icon(MdiIcons.soundbar),
    setKey: SettingBoxKey.floatingNavBar,
    defaultVal: false,
    onChanged: _onNavLayoutChanged,
  ),
  PopupModel(
    title: tr('pages.setting.models.style_settings.title_7f0fa9f3'),
    leading: const Icon(Icons.label_outline),
    value: () => Pref.floatingNavBarStyle,
    items: FloatingNavBarStyle.values,
    onSelected: (value, setState) {
      GStorage.setting.put(SettingBoxKey.floatingNavBarStyle, value.index);
      if (Get.isRegistered<MainController>()) {
        Get.find<MainController>().floatingNavBarStyle.value = value;
      }
      setState();
    },
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_156f2594'),
    leading: const Icon(MdiIcons.medalOutline),
    setKey: SettingBoxKey.showMedal,
    defaultVal: true,
    onChanged: (value) => GlobalData().showMedal = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_b7781e9a'),
    leading: Icon(Icons.download_outlined),
    setKey: SettingBoxKey.showCacheBtn,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_1a26dc9b'),
    leading: const Icon(MdiIcons.stickerCircleOutline),
    setKey: SettingBoxKey.showDecorate,
    defaultVal: true,
    onChanged: (value) => PendantAvatar.showDecorate = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_4696fac9'),
    leading: const Icon(Icons.emoji_emotions_outlined),
    setKey: SettingBoxKey.enableEmoteTooltip,
    defaultVal: true,
    onChanged: (value) => enableEmoteTooltip = value,
  ),
  NormalModel(
    leading: const Icon(Icons.calendar_view_week_outlined),
    title: tr('pages.setting.models.style_settings.title_dcf94061'),
    getSubtitle: () =>
        tr('pages.setting.models.style_settings.getsubtitle_ff6d0f65', [
          Pref.recommendCardWidth.toInt(),
          Pref.smallCardWidth.toInt(),
          MediaQuery.widthOf(Get.context!).toPrecision(2),
        ]),
    onTap: _showCardWidthDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_74ef13da'),
    leading: Icon(Icons.fit_screen_outlined),
    setKey: SettingBoxKey.removeSafeArea,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_795eaf5e'),
    leading: Icon(Icons.dark_mode_outlined),
    setKey: SettingBoxKey.darkVideoPage,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_55a41d47'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_7353d9f0'),
    leading: const Icon(Icons.view_array_outlined),
    setKey: SettingBoxKey.dynamicsWaterfallFlow,
    defaultVal: Pref.horizontalScreen,
    needReboot: true,
  ),
  PopupModel(
    title: tr('pages.setting.models.style_settings.title_f4a39655'),
    leading: const Icon(Icons.person_outlined),
    value: () => Pref.upPanelPosition,
    items: UpPanelPosition.values,
    onSelected: (value, setState) {
      GStorage.setting
          .put(SettingBoxKey.upPanelPosition, value.index)
          .whenComplete(setState);
      SmartDialog.showToast(
        tr('pages.setting.models.style_settings.showtoast_c58314ff'),
      );
    },
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_d8cab1b2'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_c56fa443'),
    leading: Icon(Icons.push_pin_outlined),
    setKey: SettingBoxKey.dynamicsShowSelfUp,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_6b8834c4'),
    leading: Icon(Icons.people_alt_outlined),
    setKey: SettingBoxKey.dynamicsShowAllFollowedUp,
    defaultVal: true,
    needReboot: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_b609b4b7'),
    leading: Icon(Icons.live_tv),
    setKey: SettingBoxKey.expandDynLivePanel,
    defaultVal: false,
    needReboot: true,
  ),
  PopupModel(
    title: tr('pages.setting.models.style_settings.title_2c879819'),
    leading: const Icon(Icons.motion_photos_on_outlined),
    value: () => Pref.dynamicBadgeType,
    items: DynamicBadgeMode.values,
    onSelected: _setDynBadge,
  ),
  PopupModel(
    title: tr('pages.setting.models.style_settings.title_78deba22'),
    leading: const Icon(MdiIcons.bellBadgeOutline),
    value: () => Pref.msgBadgeMode,
    items: DynamicBadgeMode.values,
    onSelected: _setMsgBadge,
  ),
  NormalModel(
    onTap: _showMsgUnReadDialog,
    title: tr('pages.setting.models.style_settings.title_309cb8cf'),
    leading: const Icon(MdiIcons.bellCogOutline),
    getSubtitle: () => tr(
      'pages.setting.models.style_settings.getsubtitle_6a75bccb',
      [Pref.msgUnReadTypeV2.map((item) => item.title).join('、')],
    ),
  ),
  PopupModel(
    title: tr('pages.setting.models.style_settings.title_b2bf3090'),
    leading: const Icon(MdiIcons.arrowExpandVertical),
    value: () => Pref.barHideType,
    items: BarHideType.values,
    onSelected: (value, setState) {
      GStorage.setting
          .put(SettingBoxKey.barHideType, value.index)
          .whenComplete(setState);
      SmartDialog.showToast(
        tr('pages.setting.models.style_settings.showtoast_c58314ff'),
      );
    },
  ),
  NormalModel(
    title: tr('pages.setting.models.style_settings.title_ea1515c0'),
    leading: const Icon(Icons.tab),
    getSubtitle: () => tr(
      'pages.setting.models.style_settings.getsubtitle_e2b362f1',
      [Pref.memberTab.title],
    ),
    onTap: _showMemberTabDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_e9d80d44'),
    leading: const Icon(Icons.shop_outlined),
    setKey: SettingBoxKey.showMemberShop,
    defaultVal: true,
    onChanged: (value) => MemberTabType.showMemberShop = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_0c75d140'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_e8153817'),
    leading: const Icon(Icons.vertical_align_top_outlined),
    setKey: SettingBoxKey.hideTopBar,
    defaultVal: PlatformUtils.isMobile,
    needReboot: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_180b09ca'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_b672d79f'),
    leading: const Icon(Icons.vertical_align_bottom_outlined),
    setKey: SettingBoxKey.hideBottomBar,
    defaultVal: PlatformUtils.isMobile,
    needReboot: true,
  ),
  NormalModel(
    onTap: (context, setState) => _showQualityDialog(
      context: context,
      title: Text(tr('pages.setting.models.style_settings.text_0ab5629b')),
      initValue: Pref.picQuality,
      onChanged: (picQuality) async {
        GlobalData().imgQuality = picQuality;
        await GStorage.setting.put(SettingBoxKey.defaultPicQa, picQuality);
        setState();
      },
    ),
    title: tr('pages.setting.models.style_settings.title_0ab5629b'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_6174e1eb'),
    leading: const Icon(Icons.image_outlined),
    getTrailing: (theme) =>
        Text('${Pref.picQuality}%', style: theme.textTheme.titleSmall),
  ),
  NormalModel(
    onTap: (context, setState) => _showQualityDialog(
      context: context,
      title: Text(tr('pages.setting.models.style_settings.text_8bcfab9c')),
      initValue: Pref.previewQ,
      onChanged: (picQuality) async {
        await GStorage.setting.put(SettingBoxKey.previewQuality, picQuality);
        setState();
      },
    ),
    title: tr('pages.setting.models.style_settings.title_8bcfab9c'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_6174e1eb'),
    leading: const Icon(Icons.image_outlined),
    getTrailing: (theme) =>
        Text('${Pref.previewQ}%', style: theme.textTheme.titleSmall),
  ),
  NormalModel(
    onTap: _showReduceColorDialog,
    title: tr('pages.setting.models.style_settings.title_4cb3f82f'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_05cbc693'),
    leading: const Icon(Icons.format_color_fill_outlined),
    getTrailing: (theme) => Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        color: Pref.reduceLuxColor ?? Colors.white,
        shape: BoxShape.circle,
      ),
    ),
  ),
  NormalModel(
    leading: const Icon(Icons.opacity_outlined),
    title: tr('pages.setting.models.style_settings.title_f26050c7'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_a280c9cd'),
    getTrailing: (theme) => Text(
      CustomToast.toastOpacity.toStringAsFixed(1),
      style: theme.textTheme.titleSmall,
    ),
    onTap: _showToastDialog,
  ),
  PopupModel(
    leading: const Icon(Icons.flashlight_on_outlined),
    title: tr('pages.setting.models.style_settings.title_44fb814b'),
    value: () => Pref.themeType,
    items: ThemeType.values,
    onSelected: _setThemeType,
  ),
  SwitchModel(
    leading: const Icon(Icons.invert_colors),
    title: tr('pages.setting.models.style_settings.title_9e2d11e7'),
    setKey: SettingBoxKey.isPureBlackTheme,
    defaultVal: false,
    onChanged: (value) {
      if (ThemeUtils.isDarkMode || Pref.darkVideoPage) {
        Get.updateMyAppTheme();
      }
    },
  ),
  NormalModel(
    onTap: (context, setState) => nav.open(RouteId.colorSetting),
    leading: const Icon(Icons.color_lens_outlined),
    title: tr('pages.setting.models.style_settings.title_0e61f173'),
    getSubtitle: () =>
        tr('pages.setting.models.style_settings.getsubtitle_69fb33dd', [
          Pref.dynamicColor
              ? tr('pages.setting.models.style_settings.argument_f4fc70f4')
              : tr('pages.setting.models.style_settings.argument_d66f5ca9'),
        ]),
    getTrailing: _themeTrailing,
  ),
  NormalModel(
    onTap: _showMineTabsDialog,
    title: tr('pages.setting.models.style_settings.title_413292d8'),
    leading: const Icon(Icons.person_outline),
    getSubtitle: () => tr(
      'pages.setting.models.style_settings.getsubtitle_487cbf22',
      [Pref.mineTabs.map((item) => item.label).join('、')],
    ),
  ),
  PopupModel(
    leading: const Icon(Icons.home_outlined),
    title: tr('pages.setting.models.style_settings.title_a399c7b6'),
    value: () => Pref.defaultHomePage,
    items: NavigationBarType.values,
    onSelected: (value, setState) {
      GStorage.setting
          .put(SettingBoxKey.defaultHomePage, value.index)
          .whenComplete(setState);
      SmartDialog.showToast(
        tr('pages.setting.models.style_settings.showtoast_c58314ff'),
      );
    },
  ),
  NormalModel(
    title: tr('pages.setting.models.style_settings.title_17e1b274'),
    leading: Icon(Icons.chrome_reader_mode_outlined),
    onTap: _showSpringDialog,
  ),
  NormalModel(
    onTap: (context, setState) => nav.open(
      RouteId.barSetting,
      arguments: {
        'key': SettingBoxKey.tabBarSort,
        'defaultBars': HomeTabType.values,
        'title': '首页标签页',
      },
    ),
    title: tr('pages.setting.models.style_settings.title_cd59bfa1'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_887a08fc'),
    leading: const Icon(Icons.toc_outlined),
  ),
  NormalModel(
    onTap: (context, setState) => nav.open(
      RouteId.barSetting,
      arguments: {
        'key': SettingBoxKey.navBarSort,
        'defaultBars': NavigationBarType.defaultOrder,
        'title': 'Navbar',
      },
    ),
    title: tr('pages.setting.models.style_settings.title_e610f91a'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_e731f2cd'),
    leading: const Icon(Icons.toc_outlined),
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_4a1f12a1'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_62b7b5c2'),
    leading: const Icon(Icons.badge_outlined),
    setKey: SettingBoxKey.remarkReplaceName,
    defaultVal: false,
    onChanged: (value) {
      GlobalData().remarkReplaceName = value;
      GlobalData().remarkVersion.value++;
    },
  ),
  SwitchModel(
    title: tr('pages.setting.models.style_settings.title_d5322397'),
    subtitle: tr('pages.setting.models.style_settings.subtitle_dd41860c'),
    leading: const Icon(Icons.exit_to_app_outlined),
    setKey: SettingBoxKey.directExitOnBack,
    defaultVal: false,
    onChanged: (value) => Get.find<MainController>().directExitOnBack = value,
  ),
  if (PlatformUtils.isAndroid)
    NormalModel(
      onTap: (context, setState) => nav.open(RouteId.displayModeSetting),
      title: tr('pages.setting.models.style_settings.title_a392a634'),
      leading: const Icon(Icons.autofps_select_outlined),
    ),
];

void _showQualityDialog({
  required BuildContext context,
  required Widget title,
  required int initValue,
  required ValueChanged<int> onChanged,
}) {
  showDialog<double>(
    context: context,
    builder: (context) => SliderDialog(
      value: initValue.toDouble(),
      title: title,
      min: 10,
      max: 100,
      divisions: 9,
      suffix: '%',
      precise: 0,
    ),
  ).then((result) {
    if (result != null) {
      SmartDialog.showToast(
        tr('pages.setting.models.style_settings.showtoast_c48405ac'),
      );
      onChanged(result.toInt());
    }
  });
}

void _showUiScaleDialog(BuildContext context, VoidCallback setState) {
  const minUiScale = 0.5;
  const maxUiScale = 2.0;

  double uiScale = Pref.uiScale;
  final textController = TextEditingController(
    text: uiScale.toStringAsFixed(2),
  );

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('pages.setting.models.style_settings.text_3a3ebd8a')),
      contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      content: StatefulBuilder(
        onDispose: textController.dispose,
        builder: (context, setDialogState) => Column(
          spacing: 20,
          mainAxisSize: MainAxisSize.min,
          children: [
            Slider(
              padding: .zero,
              value: uiScale,
              min: minUiScale,
              max: maxUiScale,
              secondaryTrackValue: 1.0,
              divisions: ((maxUiScale - minUiScale) * 20).toInt(),
              label: textController.text,
              onChanged: (value) => setDialogState(() {
                uiScale = value.toPrecision(2);
                textController.text = uiScale.toStringAsFixed(2);
              }),
            ),
            TextFormField(
              controller: textController,
              keyboardType: const .numberWithOptions(decimal: true),
              inputFormatters: [
                LengthLimitingTextInputFormatter(4),
                FilteringTextInputFormatter.allow(RegExp(r'[\d.]+')),
              ],
              decoration: InputDecoration(
                labelText: tr(
                  'pages.setting.models.style_settings.labeltext_92e83f4d',
                ),
                hintText: '0.50 - 2.00',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) {
                final parsed = double.tryParse(value);
                if (parsed != null &&
                    parsed >= minUiScale &&
                    parsed <= maxUiScale) {
                  setDialogState(() {
                    uiScale = parsed;
                  });
                }
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            GStorage.setting.delete(SettingBoxKey.uiScale).whenComplete(() {
              setState();
              Get.appUpdate();
              ScaledWidgetsFlutterBinding.instance.scaleFactor = 1.0;
            });
          },
          child: Text(tr('pages.setting.models.style_settings.text_cb5d682b')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            tr('pages.setting.models.style_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () {
            Navigator.pop(context);
            GStorage.setting.put(SettingBoxKey.uiScale, uiScale).whenComplete(
              () {
                setState();
                Get.appUpdate();
                ScaledWidgetsFlutterBinding.instance.scaleFactor = uiScale;
              },
            );
          },
          child: Text(tr('pages.setting.models.style_settings.text_fac2a67a')),
        ),
      ],
    ),
  );
}

void _showSpringDialog(BuildContext context, _) {
  final List<String> springDescription = Pref.springDescription
      .map((i) => i.toString())
      .toList(growable: false);
  bool physicalMode = true;

  void physical2Duration() {
    final mass = double.parse(springDescription[0]);
    final stiffness = double.parse(springDescription[1]);
    final damping = double.parse(springDescription[2]);

    final duration = math.sqrt(4 * math.pi * math.pi * mass / stiffness);
    final dampingRatio = damping / (2.0 * math.sqrt(mass * stiffness));
    final bounce = dampingRatio < 1.0
        ? 1.0 - dampingRatio
        : 1.0 / dampingRatio - 1;

    springDescription[0] = duration.toString();
    springDescription[1] = bounce.toString();
  }

  /// from [SpringDescription.withDurationAndBounce] but with higher precision
  void duration2Physical() {
    final duration = double.parse(springDescription[0]);
    final bounce = double.parse(springDescription[1]).clamp(-1.0, 1.0);

    final stiffness = 4 * math.pi * math.pi / math.pow(duration, 2);
    final dampingRatio = bounce > 0 ? 1.0 - bounce : 1.0 / (bounce + 1);
    final damping = 2 * math.sqrt(stiffness) * dampingRatio;

    springDescription[0] = '1';
    springDescription[1] = stiffness.toString();
    springDescription[2] = damping.toString();
  }

  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          Text(tr('pages.setting.models.style_settings.text_2a2a466d')),
          TextButton(
            style: TextButton.styleFrom(
              visualDensity: .compact,
              tapTargetSize: .shrinkWrap,
            ),
            onPressed: () {
              try {
                if (physicalMode) {
                  physical2Duration();
                } else {
                  duration2Physical();
                }
                physicalMode = !physicalMode;
                (context as Element).markNeedsBuild();
              } catch (e) {
                SmartDialog.showToast(e.toString());
              }
            },
            child: Text(
              physicalMode
                  ? tr('pages.setting.models.style_settings.text_3230df7f')
                  : tr('pages.setting.models.style_settings.text_ea1c89e4'),
            ),
          ),
        ],
      ),
      content: Column(
        key: ValueKey(physicalMode),
        mainAxisSize: .min,
        children: List.generate(
          physicalMode ? 3 : 2,
          (index) => TextFormField(
            autofocus: index == 0,
            initialValue: springDescription[index],
            keyboardType: .numberWithOptions(
              signed: !physicalMode && index == 1,
              decimal: true,
            ),
            onChanged: (value) => springDescription[index] = value,
            inputFormatters: [
              !physicalMode && index == 1
                  ? FilteringTextInputFormatter.allow(RegExp(r'[-\d\.]+'))
                  : FilteringTextInputFormatter.allow(RegExp(r'[\d\.]+')),
            ],
            decoration: InputDecoration(
              labelText: (physicalMode
                  ? [
                      tr(
                        'pages.setting.models.style_settings.labeltext_4084a32b',
                      ),
                      tr(
                        'pages.setting.models.style_settings.labeltext_019deb15',
                      ),
                      tr(
                        'pages.setting.models.style_settings.labeltext_fc738e51',
                      ),
                    ]
                  : [
                      tr(
                        'pages.setting.models.style_settings.labeltext_caa79af4',
                      ),
                      tr(
                        'pages.setting.models.style_settings.labeltext_4d6723e5',
                      ),
                    ])[index],
              suffixText: !physicalMode && index == 0
                  ? tr(
                      'pages.setting.models.style_settings.suffixtext_043a7187',
                    )
                  : null,
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () {
            Get.back();
            GStorage.setting.delete(SettingBoxKey.springDescription);
            SmartDialog.showToast(
              tr('pages.setting.models.style_settings.showtoast_245040c5'),
            );
          },
          child: Text(tr('pages.setting.models.style_settings.text_cb5d682b')),
        ),
        TextButton(
          onPressed: Get.back,
          child: Text(
            tr('pages.setting.models.style_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () {
            try {
              if (!physicalMode) {
                duration2Physical();
              }
              final res = springDescription.map(double.parse).toList();
              Get.back();
              GStorage.setting.put(SettingBoxKey.springDescription, res);
              kSpringDescription = SpringDescription(
                mass: res[0],
                stiffness: res[1],
                damping: res[2],
              );
              SmartDialog.showToast(
                tr('pages.setting.models.style_settings.showtoast_c48405ac'),
              );
            } catch (e) {
              SmartDialog.showToast(e.toString());
            }
          },
          child: Text(tr('pages.setting.models.style_settings.text_fac2a67a')),
        ),
      ],
    ),
  );
}

/// 侧滑开关改完立即重建主题，新打开的二级页面即时生效，不用重启。
void _onSwipeBackChanged(bool enabled) {
  ThemeUtils.applyNow();
}

/// 导航形态开关改完立即重建主框架，不用重启。
void _onNavLayoutChanged(bool enabled) {
  if (Get.isRegistered<MainController>()) {
    Get.find<MainController>().navLayoutTick.value++;
  }
}

Future<void> _showTransitionDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<Transition>(
    context: context,
    builder: (context) => SelectDialog<Transition>(
      title: tr('pages.setting.models.style_settings.title_27fdbda5'),
      value: Pref.pageTransition,
      values: Transition.values.map((e) => (e, e.name)).toList(),
    ),
  );
  if (res != null) {
    Get.rootController.defaultTransition = res;
    await GStorage.setting.put(SettingBoxKey.pageTransition, res.index);
    setState();
  }
}

Future<void> _showCardWidthDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<(double, double)>(
    context: context,
    builder: (context) => DualSliderDialog(
      title: Text(tr('pages.setting.models.style_settings.text_0d8bebbb')),
      value1: Pref.recommendCardWidth,
      value2: Pref.smallCardWidth,
      description1: Text(
        tr('pages.setting.models.style_settings.text_a29608af'),
      ),
      description2: Text(
        tr('pages.setting.models.style_settings.text_d2909f16'),
      ),
      min: 150.0,
      max: 500.0,
      divisions: 35,
      suffix: 'dp',
    ),
  );
  if (res != null) {
    await GStorage.setting.putAll({
      SettingBoxKey.recommendCardWidth: res.$1,
      SettingBoxKey.smallCardWidth: res.$2,
    });
    SmartDialog.showToast(
      tr('pages.setting.models.style_settings.showtoast_c58314ff'),
    );
    setState();
  }
}

void _showSideBarThresholdDialog(BuildContext context) {
  double threshold = Pref.sideBarThreshold;
  showDialog(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(tr('pages.setting.models.style_settings.text_7b078d9e')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              tr('pages.setting.models.style_settings.text_59453258', [
                MediaQuery.sizeOf(context).width.toStringAsFixed(1),
              ]),
            ),
            const SizedBox(height: 8),
            Text(tr('pages.setting.models.style_settings.text_2d9a7bec')),
            Slider(
              value: threshold,
              min: 400,
              max: 1000,
              divisions: 60,
              label: '${threshold.toStringAsFixed(1)}dp',
              onChanged: (value) => setState(() => threshold = value),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() => threshold = 600),
            child: Text(
              tr('pages.setting.models.style_settings.text_ba2e93e7'),
            ),
          ),
          TextButton(
            onPressed: () async {
              await GStorage.setting.put(
                SettingBoxKey.sideBarThreshold,
                threshold,
              );
              Get.back();
            },
            child: Text(
              tr('pages.setting.models.style_settings.text_fac2a67a'),
            ),
          ),
        ],
      ),
    ),
  );
}

void _setDynBadge(DynamicBadgeMode value, VoidCallback setState) {
  final mainController = Get.find<MainController>()..dynamicBadgeMode = value;
  if (value != DynamicBadgeMode.hidden) mainController.getUnreadDynamic();
  GStorage.setting
      .put(SettingBoxKey.dynamicBadgeMode, value.index)
      .whenComplete(setState);
}

void _setMsgBadge(DynamicBadgeMode value, VoidCallback setState) {
  final mainController = Get.find<MainController>()..msgBadgeMode = value;
  if (value != DynamicBadgeMode.hidden) {
    mainController.queryUnreadMsg(true);
  } else {
    mainController.clearUnreadMsg();
  }
  GStorage.setting
      .put(SettingBoxKey.msgBadgeMode, value.index)
      .whenComplete(setState);
}

Future<void> _showMsgUnReadDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<Set<MsgUnReadType>>(
    context: context,
    builder: (context) => MultiSelectDialog<MsgUnReadType>(
      title: tr('pages.setting.models.style_settings.title_309cb8cf'),
      initValues: Pref.msgUnReadTypeV2,
      values: {for (final i in MsgUnReadType.values) i: i.title},
    ),
  );
  if (res != null) {
    final mainController = Get.find<MainController>()..msgUnReadTypes = res;
    if (mainController.msgBadgeMode != DynamicBadgeMode.hidden) {
      mainController.queryUnreadMsg();
    }
    await GStorage.setting.put(
      SettingBoxKey.msgUnReadTypeV2,
      res.map((item) => item.index).toList()..sort(),
    );
    SmartDialog.showToast(
      tr('pages.setting.models.style_settings.showtoast_c48405ac'),
    );
    setState();
  }
}

void _showReduceColorDialog(BuildContext context, VoidCallback setState) {
  final reduceLuxColor = Pref.reduceLuxColor;
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      clipBehavior: Clip.hardEdge,
      contentPadding: const EdgeInsets.symmetric(vertical: 16),
      title: Text(tr('pages.setting.models.style_settings.text_ba42602c')),
      content: SlideColorPicker(
        color: reduceLuxColor ?? Colors.white,
        onChanged: (Color? color) {
          if (color != null && color != reduceLuxColor) {
            if (color == Colors.white) {
              NetworkImgLayer.reduceLuxColor = null;
              GStorage.setting.delete(SettingBoxKey.reduceLuxColor);
              SmartDialog.showToast(
                tr('pages.setting.models.style_settings.showtoast_c48405ac'),
              );
              setState();
            } else {
              void onConfirm() {
                NetworkImgLayer.reduceLuxColor = color;
                GStorage.setting.put(
                  SettingBoxKey.reduceLuxColor,
                  color.toARGB32(),
                );
                SmartDialog.showToast(
                  tr('pages.setting.models.style_settings.showtoast_c48405ac'),
                );
                setState();
              }

              if (color.computeLuminance() < 0.2) {
                showConfirmDialog(
                  context: context,
                  title: Text(
                    tr('pages.setting.models.style_settings.text_3900c54f', [
                      (color.toARGB32() & 0xFFFFFF)
                          .toRadixString(16)
                          .toUpperCase()
                          .padLeft(6),
                    ]),
                  ),
                  content: Text(
                    tr('pages.setting.models.style_settings.text_da86c484'),
                  ),
                  onConfirm: onConfirm,
                );
              } else {
                onConfirm();
              }
            }
          }
        },
      ),
    ),
  );
}

Future<void> _showToastDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<double>(
    context: context,
    builder: (context) => SliderDialog(
      title: Text(tr('pages.setting.models.style_settings.text_930fd61a')),
      value: CustomToast.toastOpacity,
      min: 0.0,
      max: 1.0,
      divisions: 10,
    ),
  );
  if (res != null) {
    CustomToast.toastOpacity = res;
    await GStorage.setting.put(SettingBoxKey.defaultToastOp, res);
    SmartDialog.showToast(
      tr('pages.setting.models.style_settings.showtoast_c48405ac'),
    );
    setState();
  }
}

void _setThemeType(ThemeType value, VoidCallback setState) {
  try {
    Get.find<MineController>().themeType.value = value;
  } catch (_) {}
  GStorage.setting.put(SettingBoxKey.themeMode, value.index);
  Get.changeThemeMode(ThemeUtils.themeMode = value.toThemeMode);
  setState();
}

NormalModel _useSSDModel() {
  final file = File(path.join(appSupportDirPath, 'use_ssd'));
  void onChanged(BuildContext context, VoidCallback setState) {
    (file.existsSync() ? file.tryDel() : file.create()).whenComplete(setState);
  }

  return NormalModel(
    title: tr('pages.setting.models.style_settings.title_36d154f3'),
    leading: const Icon(Icons.web_asset),
    onTap: onChanged,
    getTrailing: (theme) => Builder(
      builder: (context) => Transform.scale(
        scale: 0.8,
        alignment: .centerRight,
        child: Switch(
          value: file.existsSync(),
          onChanged: (_) =>
              onChanged(context, (context as Element).markNeedsBuild),
        ),
      ),
    ),
  );
}

Widget _themeTrailing(ThemeData theme) {
  if (Pref.dynamicColor) {
    return Icon(Icons.color_lens_rounded, color: theme.colorScheme.primary);
  }
  final customColor = Pref.customColor;
  final color =
      colorThemeTypes.elementAtOrNull(customColor)?.color ?? Color(customColor);
  return SizedBox.square(
    dimension: 20,
    child: ColorPalette(
      colorScheme: color.asColorSchemeSeed(
        Pref.schemeVariant,
        theme.brightness,
      ),
      selected: false,
      showBgColor: false,
    ),
  );
}

void _onHorizontalScreenChanged(bool value) {
  if (value) {
    fullMode();
  } else {
    portraitUpMode();
  }
}

Future<void> _showMineTabsDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<List<MineTabType>>(
    context: context,
    builder: (context) => OrderedMultiSelectDialog<MineTabType>(
      title: Text(tr('pages.setting.models.style_settings.text_413292d8')),
      initValues: Pref.mineTabs,
      values: {for (final i in MineTabType.values) i: i.label},
    ),
  );
  if (res != null) {
    await GStorage.setting.put(
      SettingBoxKey.mineTabs,
      res.map((item) => item.index).toList(),
    );
    SmartDialog.showToast(
      tr('pages.setting.models.style_settings.showtoast_c58314ff'),
    );
    setState();
  }
}

Future<void> _showMemberTabDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<MemberTabType>(
    context: context,
    builder: (context) => SelectDialog<MemberTabType>(
      title: tr('pages.setting.models.style_settings.title_ea1515c0'),
      value: Pref.memberTab,
      values: MemberTabType.values.map((e) => (e, e.title)).toList(),
    ),
  );
  if (res != null) {
    await GStorage.setting.put(SettingBoxKey.memberTab, res.index);
    setState();
  }
}

void _showReadingSettings(BuildContext context, VoidCallback setState) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * .9,
    ),
    builder: (context) => ArticleReadingSettingsPanel(
      settings: ArticleReadingSettings.load(),
      onSpeechSettings: () => showArticleSpeechSettings(context),
      onChanged: (value) {
        value.save().catchError((Object error) {
          SmartDialog.showToast(
            tr('pages.setting.models.style_settings.showtoast_13c45d19'),
          );
        });
      },
    ),
  );
}
