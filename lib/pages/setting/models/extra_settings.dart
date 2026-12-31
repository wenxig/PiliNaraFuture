import 'dart:io' show Directory;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide RefreshIndicator;

import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart'
    show RefreshIndicator, displacement, refreshDragExtent;
import 'package:pilinarafuture/common/widgets/image_grid/image_grid_view.dart'
    show ImageGridView, ImageModel;
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/downloads/presentation/scope.dart';
import 'package:pilinarafuture/http/browser_relay.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';
import 'package:pilinarafuture/pages/common/slide/common_slide_page.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/widgets/browser_relay_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/network_proxy_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/slider_dialog.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';
import 'package:pilinarafuture/settings/layout_defaults.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/desktop/window_controller.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/filtering_text.dart';
import 'package:pilinarafuture/utils/image_utils.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/update.dart';
import 'package:pilinarafuture/utils/utils.dart';

List<SettingsModel> get extraSettings => [
  if (PlatformUtils.isDesktop) ...[
    SwitchModel(
      title: tr('pages.setting.models.extra_settings.title_3c6a81ba'),
      leading: const Icon(Icons.exit_to_app),
      setKey: SettingBoxKey.minimizeOnExit,
      defaultVal: true,
      onChanged: (value) => WindowController.instance.minimizeOnExit = value,
    ),
    NormalModel(
      title: tr('pages.setting.models.extra_settings.title_1710653c'),
      getSubtitle: () => Pref.downloadPath ?? defDownloadPath,
      subtitleOf: (context) => context.downloads.queue.directory,
      leading: const Icon(Icons.storage),
      onTap: _showDownPathDialog,
    ),
  ] else if (PlatformUtils.isAndroid)
    SwitchModel(
      title: tr('pages.setting.models.extra_settings.title_566df2fe'),
      subtitle: tr('pages.setting.models.extra_settings.subtitle_ce783e21'),
      leading: const Icon(Icons.storage),
      setKey: SettingBoxKey.enableDocProvider,
      defaultVal: Pref.enableDocProvider,
      onChanged: PiliAndroidHelper.updateDocProvider,
    ),
  SplitModel(
    normalModel: NormalModel.split(
      title: tr('pages.setting.models.extra_settings.title_2432833d'),
      subtitle: tr('pages.setting.models.extra_settings.subtitle_1fa11dc3'),
      leading: const Icon(CustomIcons.shield_play_arrow),
    ),
    switchModel: SwitchModel.split(
      defaultVal: true,
      setKey: SettingBoxKey.enableSponsorBlock,
      onTap: (context) => nav.open(RouteId.sponsorBlock),
    ),
  ),
  PopupModel<SkipType>(
    title: tr('pages.setting.models.extra_settings.title_5acb99b7'),
    leading: const Icon(MdiIcons.debugStepOver),
    value: () => Pref.pgcSkipType,
    items: SkipType.values,
    onSelected: (value, setState) =>
        prefs.write(K.pgcSkipType.to(value.index)).whenComplete(setState),
  ),
  NormalModel(
    title: tr('pages.setting.models.extra_settings.title_d3ac2a10'),
    leading: const Icon(Icons.auto_awesome),
    getSubtitle: () =>
        tr('pages.setting.models.extra_settings.getsubtitle_619415e5'),
    onTap: (context, _) => nav.open(RouteId.aiSetting),
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_eb1ec83f'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_c30efc4e'),
    leading: const Icon(Icons.security),
    needReboot: true,
    setKey: SettingBoxKey.badCertificateCallback,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_864c8572'),
    leading: const Icon(Icons.open_in_browser),
    setKey: SettingBoxKey.openInBrowser,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_39f0abd4'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_8dba2b4a'),
    leading: const Icon(Icons.vertical_align_top),
    setKey: SettingBoxKey.enableCurrentPageRefresh,
    defaultVal: false,
  ),
  NormalModel(
    title: tr('pages.setting.models.extra_settings.title_9eadad4f'),
    getSubtitle: () => tr(
      'pages.setting.models.extra_settings.getsubtitle_92bd2c8d',
      [Pref.touchSlopH, deviceTouchSlop],
    ),
    onTap: _showTouchSlopDialog,
    leading: const Icon(Icons.pan_tool_alt_outlined),
  ),
  NormalModel(
    title: tr('pages.setting.models.extra_settings.title_07d73f9d'),
    leading: const Icon(Icons.height),
    getSubtitle: () => tr(
      'pages.setting.models.extra_settings.getsubtitle_028a0186',
      [Pref.refreshDisplacement, refreshDragExtent],
    ),
    onTap: _showRefreshDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_0f7b2416'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_95911236'),
    leading: const Icon(Icons.local_fire_department_outlined),
    setKey: SettingBoxKey.showHotRcmd,
    defaultVal: true,
    needReboot: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_bef004a1'),
    leading: const Icon(Icons.search),
    setKey: SettingBoxKey.searchSuggestion,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_d7966160'),
    leading: const Icon(Icons.history),
    setKey: SettingBoxKey.recordSearchHistory,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_d93209fd'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_0042352e'),
    leading: const Icon(Icons.label_outline),
    setKey: SettingBoxKey.showRcmdReason,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_3492a671'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_5947126d'),
    leading: const Icon(Icons.image_outlined),
    setKey: SettingBoxKey.enableLivePhoto,
    defaultVal: true,
    onChanged: (value) => ImageModel.enableLivePhoto = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_17516cdf'),
    leading: const Icon(CustomIcons.touch_app_rotate_270),
    setKey: SettingBoxKey.slideDismissReplyPage,
    defaultVal: PlatformUtils.isIOS,
    onChanged: (value) => CommonSlideMixin.slideDismissReplyPage = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_e751debf'),
    leading: const Icon(MdiIcons.chartTimelineVariantShimmer),
    setKey: SettingBoxKey.showPgcTimeline,
    defaultVal: true,
    needReboot: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_27f31226'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_54b0c505'),
    leading: const Icon(Icons.download_for_offline_outlined),
    setKey: SettingBoxKey.silentDownImg,
    defaultVal: false,
    onChanged: (value) => ImageUtils.silentDownImg = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_afbf1218'),
    leading: const Icon(Icons.menu),
    setKey: SettingBoxKey.enableImgMenu,
    defaultVal: true,
    onChanged: (value) => ImageGridView.enableImgMenu = value,
  ),
  SwitchModel(
    setKey: SettingBoxKey.feedBackEnable,
    defaultVal: true,
    onChanged: (value) {
      enableFeedback = value;
      feedBack();
    },
    leading: const Icon(Icons.vibration_outlined),
    title: tr('pages.setting.models.extra_settings.title_4772e064'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_59130fcd'),
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_7596dbc8'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_f33c5cb4'),
    leading: const Icon(Icons.data_thresholding_outlined),
    setKey: SettingBoxKey.enableHotKey,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_b6dfe361'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_238cd7c3'),
    leading: const Icon(Icons.search_outlined),
    setKey: SettingBoxKey.enableSearchRcmd,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_e640b879'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_a1f49bf0'),
    leading: const Icon(Icons.whatshot_outlined),
    setKey: SettingBoxKey.enableSearchWord,
    defaultVal: true,
    onChanged: (val) {
      try {
        final controller = Get.find<HomeController>()..enableSearchWord = val;
        if (val) {
          controller.querySearchDefault();
        } else {
          controller.defaultSearch.value = '';
        }
      } catch (_) {}
    },
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_ffe396ff'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_6ed632f1'),
    leading: const Icon(Icons.bookmark_add_outlined),
    setKey: SettingBoxKey.enableQuickFav,
    onTap: _showFavDialog,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_bb536eda'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_f62c9cf5'),
    leading: const Icon(Icons.engineering_outlined),
    setKey: SettingBoxKey.enableAi,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_8b3234a1'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_5572bfcd'),
    leading: const Icon(Icons.beach_access_outlined),
    setKey: SettingBoxKey.disableLikeMsg,
    defaultVal: false,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_c9638a03'),
    leading: const Icon(Icons.swap_horizontal_circle_outlined),
    setKey: SettingBoxKey.enableHttp2,
    defaultVal: true,
    needReboot: true,
  ),
  NormalModel(
    title: tr('pages.setting.models.extra_settings.title_8b942af7'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_040fcb0c'),
    leading: const Icon(Icons.repeat),
    onTap: _showReplyCountDialog,
  ),
  NormalModel(
    title: tr('pages.setting.models.extra_settings.title_b7ac5df1'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_8eebdb4c'),
    leading: const Icon(Icons.more_time_outlined),
    onTap: _showReplyDelayDialog,
  ),
  NormalModel(
    title: tr('proxy.title'),
    getSubtitle: () {
      if (kIsWeb) {
        return BrowserRelay.current.address.isEmpty
            ? tr('proxy.webDefault')
            : tr('proxy.web');
      }
      final mode = NetworkProxy.mode;
      final label = proxyModeLabel(mode);
      if (mode == .direct) return label;
      return "$label · ${prefs.read(K.proxyAll) ? tr('proxy.all') : tr('proxy.api')}";
    },
    leading: const Icon(Icons.settings_ethernet),
    onTap: (context, refresh) async {
      if (await showDialog<bool>(
            context: context,
            builder: (_) => kIsWeb
                ? const BrowserRelayDialog()
                : const NetworkProxyDialog(),
          ) ==
          true) {
        refresh();
      }
    },
  ),
  NormalModel(
    title: tr('pages.setting.models.extra_settings.title_4e78f558'),
    getSubtitle: () => tr(
      'pages.setting.models.extra_settings.getsubtitle_81af824c',
      [Pref.maxCacheSize.formatSize],
    ),
    leading: const Icon(Icons.delete_outlined),
    onTap: _showCacheDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.extra_settings.title_7f68ebad'),
    subtitle: tr('pages.setting.models.extra_settings.subtitle_5f0cee62'),
    leading: const Icon(Icons.system_update_alt),
    setKey: SettingBoxKey.autoUpdate,
    defaultVal: true,
    onChanged: (val) {
      if (val) {
        Update.checkUpdate(false);
      }
    },
  ),
  SwitchModel(
    title: tr('utils.update.preRelease'),
    subtitle: tr('utils.update.preRelease.help'),
    leading: const Icon(Icons.science_outlined),
    setKey: SettingBoxKey.preReleaseUpdate,
    defaultVal: false,
  ),
  if (PlatformUtils.isAndroid)
    SwitchModel(
      title: tr('pages.setting.models.extra_settings.title_973262be'),
      subtitle: tr('pages.setting.models.extra_settings.subtitle_37297f55'),
      leading: const Icon(Icons.restore),
      setKey: SettingBoxKey.enableAndroidRouteRestore,
      defaultVal: true,
      onChanged: (_) => RouteRestoreService.instance.savePreferenceChange(),
    ),
];

void _showDownPathDialog(BuildContext context, VoidCallback setState) {
  final downloads = context.downloads.queue;
  final downloadPath = downloads.directory;

  Future<void> select(String root) async {
    try {
      final result = await downloads.changeDirectory(root);
      if (result == null || !context.mounted) return;
      setState();
      if (result.invalid > 0) {
        SmartDialog.showToast(
          tr('download.directory.invalid', [result.invalid]),
        );
      }
    } catch (_) {
      if (context.mounted) {
        SmartDialog.showToast(tr('download.directory.failed'));
      }
    }
  }

  showDialog(
    context: context,
    builder: (context) => SimpleDialog(
      clipBehavior: Clip.hardEdge,
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        DialogOption(
          onPressed: () {
            finishRoute(context);
            PathUtils.openDir(downloadPath);
          },
          child: Text(tr('pages.setting.models.extra_settings.text_c771248e')),
        ),
        DialogOption(
          onPressed: () {
            finishRoute(context);
            Utils.copyText(downloadPath);
          },
          child: Text(
            tr('pages.setting.models.extra_settings.text_63d90d97'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        DialogOption(
          onPressed: () {
            finishRoute(context);
            select(defDownloadPath);
          },
          child: Text(
            tr('pages.setting.models.extra_settings.text_cb5d682b'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
        DialogOption(
          onPressed: () async {
            finishRoute(context);
            final directory = await FilePicker.pickDirectory(
              initialDirectory: Directory(downloadPath).existsSync()
                  ? downloadPath
                  : null,
            );
            final path = directory?.toFilePath();
            if (path != null) await select(path);
          },
          child: Text(
            tr('pages.setting.models.extra_settings.text_ccdbf516'),
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    ),
  );
}

void _showTouchSlopDialog(BuildContext context, VoidCallback setState) {
  String initialValue = Pref.touchSlopH.toString();
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('pages.setting.models.extra_settings.text_9eadad4f')),
      content: TextFormField(
        autofocus: true,
        initialValue: initialValue,
        keyboardType: const .numberWithOptions(decimal: true),
        onChanged: (value) => initialValue = value,
        inputFormatters: FilteringText.decimal,
      ),
      actions: [
        TextButton(
          onPressed: () => finishRoute(context),
          child: Text(
            tr('pages.setting.models.extra_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () async {
            try {
              final val = double.parse(initialValue);
              finishRoute(context);
              await prefs.write(K.touchSlopH.to(val));
              setState();
            } catch (e) {
              SmartDialog.showToast(e.toString());
            }
          },
          child: Text(tr('pages.setting.models.extra_settings.text_fac2a67a')),
        ),
      ],
    ),
  );
}

Future<void> _showRefreshDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<double>(
    context: context,
    builder: (context) => SliderDialog(
      title: Text(tr('pages.setting.models.extra_settings.text_07d73f9d')),
      min: 10.0,
      max: 100.0,
      divisions: 9,
      value: Pref.refreshDisplacement,
    ),
  );
  if (res != null) {
    displacement = res;
    await prefs.write(K.refreshDisplacement.to(res));
    if (WidgetsBinding.instance.rootElement case final context?) {
      context.visitChildElements(_visitor);
    }
    setState();
  }
}

void _visitor(Element context) {
  if (!context.mounted) return;
  if (context.widget is RefreshIndicator) {
    context.markNeedsBuild();
  } else {
    context.visitChildren(_visitor);
  }
}

Future<void> _showFavDialog(BuildContext context) async {
  if (activeAccounts.main.isLogin) {
    final res = await FavHttp.allFavFolders(activeAccounts.main.mid);
    if (res case Success(:final response)) {
      final list = response.list;
      if (list == null || list.isEmpty) {
        return;
      }
      final quickFavId = Pref.quickFavId;
      if (!context.mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          clipBehavior: Clip.hardEdge,
          title: Text(tr('pages.setting.models.extra_settings.text_20581156')),
          contentPadding: const EdgeInsets.only(top: 5, bottom: 18),
          content: SingleChildScrollView(
            child: RadioGroup(
              onChanged: (value) {
                finishRoute(context);
                prefs.write(K.quickFavId.optional(value));
                SmartDialog.showToast(
                  tr('pages.setting.models.extra_settings.showtoast_c48405ac'),
                );
              },
              groupValue: quickFavId,
              child: Column(
                children: list
                    .map(
                      (item) => RadioListTile(
                        toggleable: true,
                        dense: true,
                        title: Text(item.title),
                        value: item.id,
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ),
      );
    } else {
      res.toast();
    }
  }
}

Future<void> _showReplyCountDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<double>(
    context: context,
    builder: (context) => SliderDialog(
      title: Text(tr('pages.setting.models.extra_settings.text_8b942af7')),
      min: 0,
      max: 8,
      divisions: 8,
      precise: 0,
      value: Pref.retryCount.toDouble(),
    ),
  );
  if (res != null) {
    await prefs.write(K.retryCount.to(res.toInt()));
    setState();
    SmartDialog.showToast(
      tr('pages.setting.models.extra_settings.showtoast_c58314ff'),
    );
  }
}

Future<void> _showReplyDelayDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<double>(
    context: context,
    builder: (context) => SliderDialog(
      title: Text(tr('pages.setting.models.extra_settings.text_b7ac5df1')),
      min: 0,
      max: 1000,
      divisions: 10,
      precise: 0,
      value: Pref.retryDelay.toDouble(),
      suffix: 'ms',
    ),
  );
  if (res != null) {
    await prefs.write(K.retryDelay.to(res.toInt()));
    setState();
    SmartDialog.showToast(
      tr('pages.setting.models.extra_settings.showtoast_c58314ff'),
    );
  }
}

void _showCacheDialog(BuildContext context, VoidCallback setState) {
  String valueStr = '';
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('pages.setting.models.extra_settings.text_4e78f558')),
      content: TextField(
        maxLength: 6,
        autofocus: true,
        onChanged: (value) => valueStr = value,
        keyboardType: TextInputType.number,
        inputFormatters: FilteringText.decimal,
        decoration: InputDecoration(
          suffixText: tr(
            'pages.setting.models.extra_settings.suffixtext_1d09f6fa',
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => finishRoute(context),
          child: Text(
            tr('pages.setting.models.extra_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () async {
            try {
              final val = num.parse(valueStr);
              finishRoute(context);
              await prefs.write(K.maxCacheSize.to((val * 1024 * 1024).round()));
              setState();
            } catch (e) {
              SmartDialog.showToast(e.toString());
            }
          },
          child: Text(tr('pages.setting.models.extra_settings.text_fac2a67a')),
        ),
      ],
    ),
  );
}
