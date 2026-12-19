import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/models/common/rcmd_source.dart';
import 'package:pilinarafuture/pages/rcmd/controller.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/widgets/ordered_multi_select_dialog.dart';
import 'package:pilinarafuture/utils/global_data.dart';
import 'package:pilinarafuture/utils/recommend_filter.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/user_whitelist.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

List<SettingsModel> get recommendSettings => [
  NormalModel(
    title: tr('pages.setting.models.recommend_settings.title_5220ffc2'),
    leading: const Icon(Icons.model_training_outlined),
    getSubtitle: () => Pref.rcmdSources.map((e) => e.label).join(' → '),
    onTap: _showRcmdModeDialog,
  ),
  getVideoFilterSelectModel(
    title: tr('pages.setting.models.recommend_settings.title_a21981c4'),
    suffix: '条',
    key: SettingBoxKey.rcmdLoadLimit,
    values: [0, 10, 20, 30],
    isFilter: false,
    getValue: () => Pref.rcmdLoadLimit,
    saveValue: Pref.setRcmdLoadLimit,
    valueLabelBuilder: (value) => value == 0
        ? tr(
            'pages.setting.models.recommend_settings.valuelabelbuilder_65feea2c',
          )
        : tr(
            'pages.setting.models.recommend_settings.valuelabelbuilder_376dc4ca',
            [value],
          ),
    subtitleBuilder: (value) =>
        tr('pages.setting.models.recommend_settings.subtitlebuilder_f4fa83aa', [
          value == 0
              ? tr('pages.setting.models.recommend_settings.argument_65feea2c')
              : tr(
                  'pages.setting.models.recommend_settings.argument_376dc4ca',
                  [value],
                ),
        ]),
    customValueValidator: (value) => value > 0
        ? null
        : tr(
            'pages.setting.models.recommend_settings.customvaluevalidator_b8fb2c49',
          ),
  ),
  SwitchModel(
    title: tr('pages.setting.models.recommend_settings.title_74599c52'),
    subtitle: tr('pages.setting.models.recommend_settings.subtitle_9a789eb9'),
    leading: const Icon(Icons.refresh),
    setKey: SettingBoxKey.enableSaveLastData,
    defaultVal: true,
    onChanged: (value) {
      try {
        Get.find<RcmdController>()
          ..enableSaveLastData = value
          ..lastRefreshAt = null
          ..loadingState.refresh();
      } catch (e) {
        if (kDebugMode) debugPrint('$e');
      }
    },
  ),
  SwitchModel(
    title: tr('pages.setting.models.recommend_settings.title_a1448314'),
    subtitle: tr('pages.setting.models.recommend_settings.subtitle_545f2ef6'),
    leading: const Icon(Icons.tips_and_updates_outlined),
    setKey: SettingBoxKey.savedRcmdTip,
    defaultVal: true,
    onChanged: (value) {
      try {
        Get.find<RcmdController>()
          ..savedRcmdTip = value
          ..lastRefreshAt = null
          ..loadingState.refresh();
      } catch (e) {
        if (kDebugMode) debugPrint('$e');
      }
    },
  ),
  getVideoFilterSelectModel(
    title: tr('pages.setting.models.recommend_settings.title_79af09e6'),
    suffix: '%',
    key: SettingBoxKey.minLikeRatioForRecommend,
    values: [0, 1, 2, 3, 4],
    onChanged: (value) => RecommendFilter.minLikeRatioForRecommend = value,
    filterScope: tr(
      'pages.setting.models.recommend_settings.filterscope_2f532f89',
    ),
  ),
  getListBanWordModel(
    title: tr('pages.setting.models.recommend_settings.title_54f5bb75'),
    key: SettingBoxKey.banWordForRecommend,
    onChanged: (value) {
      RecommendFilter.rcmdRegExp = value;
      RecommendFilter.enableFilter = value.isNotEmpty;
    },
    banScope: tr('pages.setting.models.recommend_settings.banscope_d5803213'),
  ),
  getListBanWordModel(
    title: tr('pages.setting.models.recommend_settings.title_bdd6d9e4'),
    key: SettingBoxKey.banWordForRecommendUpName,
    onChanged: (value) {
      RecommendFilter.rcmdUpNameRegExp = value;
      RecommendFilter.enableUpNameFilter = value.isNotEmpty;
    },
  ),
  getListBanWordModel(
    title: tr('pages.setting.models.recommend_settings.title_e504838d'),
    key: SettingBoxKey.banWordForZone,
    onChanged: (value) {
      VideoHttp.zoneRegExp = value;
      VideoHttp.enableFilter = value.isNotEmpty;
    },
    banScope: tr('pages.setting.models.recommend_settings.banscope_00ce38ba'),
  ),
  getListUidWithNameModel(
    title: tr('pages.setting.models.recommend_settings.title_1d67f022'),
    getUidsMap: () => Pref.recommendBlockedMids,
    setUidsMap: (uidsMap) {
      Pref.recommendBlockedMids = uidsMap;
      GlobalData().recommendBlockedMids = uidsMap;
      RecommendFilter.recommendBlockedMids = uidsMap;
    },
    onUpdate: () {
      // Changes are immediately reflected
    },
  ),
  getListUidWithNameModel(
    title: tr('pages.setting.models.recommend_settings.title_75828045'),
    leading: const Icon(Icons.person_add_alt_1_outlined),
    emptySubtitle: tr(
      'pages.setting.models.recommend_settings.emptysubtitle_10f0109c',
    ),
    countSubtitleBuilder: (count) => tr(
      'pages.setting.models.recommend_settings.countsubtitlebuilder_e7ff21a0',
      [count],
    ),
    getUidsMap: () => Pref.whitelistMids,
    setUidsMap: UserWhitelist.save,
    onUpdate: () {
      // Changes are immediately reflected
    },
  ),
  getVideoFilterSelectModel(
    title: tr('pages.setting.models.recommend_settings.title_27166564'),
    suffix: 's',
    key: SettingBoxKey.minDurationForRcmd,
    values: [0, 30, 60, 90, 120],
    onChanged: (value) => RecommendFilter.minDurationForRcmd = value,
    filterScope: tr(
      'pages.setting.models.recommend_settings.filterscope_f3dde770',
    ),
  ),
  getVideoFilterSelectModel(
    title: tr('pages.setting.models.recommend_settings.title_c33f56e5'),
    key: SettingBoxKey.minPlayForRcmd,
    values: [0, 50, 100, 500, 1000],
    onChanged: (value) => RecommendFilter.minPlayForRcmd = value,
    filterScope: tr(
      'pages.setting.models.recommend_settings.filterscope_d5803213',
    ),
  ),
  NormalModel(
    title: tr('pages.setting.models.recommend_settings.title_0a4daa34'),
    leading: const Icon(Icons.block_outlined),
    getSubtitle: () => Pref.rcmdSources.contains(RcmdSource.app)
        ? tr('pages.setting.models.recommend_settings.getsubtitle_c8e2dea8')
        : tr('pages.setting.models.recommend_settings.getsubtitle_68dc0f81'),
    getTrailing: (_) => StreamBuilder<BoxEvent>(
      stream: GStorage.setting.watch().where(
        (event) =>
            event.key == SettingBoxKey.rcmdSources ||
            event.key == SettingBoxKey.removeBlockedRcmd,
      ),
      builder: (_, _) => Switch(
        value: Pref.removeBlockedRcmd,
        onChanged: Pref.rcmdSources.contains(RcmdSource.app)
            ? (value) {
                GStorage.setting.put(SettingBoxKey.removeBlockedRcmd, value);
              }
            : null,
      ),
    ),
    onTap: (context, setState) {
      if (!Pref.rcmdSources.contains(RcmdSource.app)) {
        return;
      }
      GStorage.setting.put(
        SettingBoxKey.removeBlockedRcmd,
        !Pref.removeBlockedRcmd,
      );
      setState();
    },
  ),
  SwitchModel(
    title: tr('pages.setting.models.recommend_settings.title_e0fbb551'),
    subtitle: tr('pages.setting.models.recommend_settings.subtitle_e2018844'),
    leading: const Icon(Icons.favorite_border_outlined),
    setKey: SettingBoxKey.exemptFilterForFollowed,
    defaultVal: true,
    onChanged: (value) => RecommendFilter.exemptFilterForFollowed = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.recommend_settings.title_cc7027a5'),
    subtitle: tr('pages.setting.models.recommend_settings.subtitle_86e06051'),
    leading: const Icon(Icons.explore_outlined),
    setKey: SettingBoxKey.applyFilterToRelatedVideos,
    defaultVal: true,
    onChanged: (value) => RecommendFilter.applyFilterToRelatedVideos = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.recommend_settings.title_ec17c596'),
    subtitle: tr('pages.setting.models.recommend_settings.subtitle_9557819d'),
    leading: const Icon(Icons.local_fire_department_outlined),
    setKey: SettingBoxKey.applyFilterToHotVideos,
    defaultVal: false,
    onChanged: (value) => RecommendFilter.applyFilterToHotVideos = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.recommend_settings.title_cbc572d9'),
    subtitle: tr('pages.setting.models.recommend_settings.subtitle_7fdd0364'),
    leading: const Icon(Icons.leaderboard_outlined),
    setKey: SettingBoxKey.applyFilterToRankVideos,
    defaultVal: false,
    onChanged: (value) => RecommendFilter.applyFilterToRankVideos = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.recommend_settings.title_d7dcf2ff'),
    subtitle: tr('pages.setting.models.recommend_settings.subtitle_35349a4a'),
    leading: const Icon(Icons.search_off_outlined),
    setKey: SettingBoxKey.applyFilterToSearch,
    defaultVal: false,
    onChanged: (value) => RecommendFilter.applyFilterToSearch = value,
  ),
  WidgetModel(
    searchTitle: tr(
      'pages.setting.models.recommend_settings.searchtitle_bcb9b03d',
    ),
    searchSubtitle: '手动搜索、链接跳转不受过滤器影响',
    child: Builder(
      builder: (context) {
        final theme = Theme.of(context);
        return ListTile(
          dense: true,
          subtitle: Text(
            tr('pages.setting.models.recommend_settings.text_731ea0f8'),
            style: theme.textTheme.labelSmall!.copyWith(
              color: theme.colorScheme.outline.withValues(alpha: 0.7),
            ),
          ),
        );
      },
    ),
  ),
];

Future<void> _showRcmdModeDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showDialog<List<RcmdSource>>(
    context: context,
    builder: (context) => OrderedMultiSelectDialog<RcmdSource>(
      title: Text(tr('pages.setting.models.recommend_settings.text_58502cb7')),
      initValues: Pref.rcmdSources,
      values: {for (final source in RcmdSource.values) source: source.label},
      minSelections: 1,
      subtitleBuilder: (context, source) => Text(switch (source) {
        RcmdSource.app => tr(
          'pages.setting.models.recommend_settings.text_0e58c848',
        ),
        RcmdSource.web => tr(
          'pages.setting.models.recommend_settings.text_4af0c525',
        ),
        RcmdSource.desktop => tr(
          'pages.setting.models.recommend_settings.text_c017a8a7',
        ),
      }),
    ),
  );
  if (res == null || res.isEmpty) return;
  await Pref.setRcmdSources(res);
  setState();
  if (Get.isRegistered<RcmdController>()) {
    Get.find<RcmdController>().switchSources(res);
  }
  SmartDialog.showToast(
    tr('pages.setting.models.recommend_settings.showtoast_dc36482e', [
      res.map((e) => e.label).join(' → '),
    ]),
  );
}
