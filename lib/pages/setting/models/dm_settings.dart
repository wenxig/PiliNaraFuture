import 'dart:math' show max;

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide RefreshIndicator;

import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/dm_chart_source.dart';
import 'package:pilinarafuture/pages/setting/models/model.dart';
import 'package:pilinarafuture/pages/setting/pages/danmaku_merge_setting.dart';
import 'package:pilinarafuture/pages/setting/widgets/multi_select_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/select_dialog.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/filtering_text.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

List<SettingsModel> get dmSettings => [
  NormalModel(
    title: tr('pages.setting.models.dm_settings.title_7a23b5ec'),
    leading: const Icon(Icons.block),
    onTap: (context, setState) => nav.open(RouteId.danmakuBlock),
  ),
  NormalModel(
    title: tr('pages.setting.models.dm_settings.title_0f19adad'),
    leading: const Icon(Icons.filter_list),
    onTap: _showBlockTypes,
  ),
  SwitchModel(
    title: tr('pages.setting.models.dm_settings.title_df761931'),
    leading: const Icon(CustomIcons.dm_settings),
    setKey: SettingBoxKey.danmakuMassiveMode,
    defaultVal: true,
    onChanged: (value) => DanmakuOptions.danmakuMassiveMode = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.dm_settings.title_774b9d0b'),
    leading: const Icon(CustomIcons.dm_settings),
    setKey: SettingBoxKey.danmakuStatic2Scroll,
    defaultVal: false,
    onChanged: (value) => DanmakuOptions.danmakuStatic2Scroll = value,
  ),
  SwitchModel(
    title: tr('pages.setting.models.dm_settings.title_a00f69bd'),
    leading: const Icon(CustomIcons.dm_settings),
    setKey: SettingBoxKey.danmakuFixedV,
    defaultVal: false,
    onChanged: (value) => DanmakuOptions.danmakuFixedV = value,
  ),

  SwitchModel(
    title: tr('pages.setting.models.dm_settings.title_3cee5be3'),
    leading: const Icon(Icons.live_tv),
    setKey: SettingBoxKey.enableShowLiveDanmaku,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.dm_settings.title_24dd5d06'),
    leading: const Icon(CustomIcons.dm_settings),
    setKey: SettingBoxKey.fullDanmaku,
    defaultVal: false,
  ),
  sliderSetting(
    title: tr('pages.setting.models.dm_settings.title_4dba62bf'),
    key: K.danmakuShowArea,
    read: () => Pref.danmakuShowArea,
    min: 0.1,
    max: 1,
    onSaved: (value) => DanmakuOptions.danmakuShowArea = value.toDouble(),
  ),
  sliderSetting(
    title: tr('pages.setting.models.dm_settings.title_d3d8e708'),
    key: K.danmakuOpacity,
    read: () => Pref.danmakuOpacity,
    min: 0,
    max: 1,
  ),
  SwitchModel(
    title: tr('pages.setting.models.dm_settings.small'),
    subtitle: tr('pages.setting.models.dm_settings.small_hint'),
    leading: const Icon(Icons.format_size),
    setKey: SettingBoxKey.enableSmallDanmaku,
    inverted: true,
    defaultVal: true,
    onChanged: (value) => DanmakuOptions.enableSmallDanmaku = value,
  ),
  sliderSetting(
    title: tr('pages.setting.models.dm_settings.title_ba0be1da'),
    key: K.danmakuFontScale,
    read: () => Pref.danmakuFontScale,
    min: 0.5,
    max: 2.5,
    onSaved: (value) => DanmakuOptions.danmakuFontScale = value.toDouble(),
  ),
  sliderSetting(
    title: tr('pages.setting.models.dm_settings.title_88a72d5d'),
    key: K.danmakuFontScaleFS,
    read: () => Pref.danmakuFontScaleFS,
    min: 0.5,
    max: 2.5,
    onSaved: (value) => DanmakuOptions.danmakuFontScaleFS = value.toDouble(),
  ),
  sliderSetting(
    title: tr('pages.setting.models.dm_settings.featured_scale'),
    key: K.featuredDanmakuScale,
    read: () => prefs.read(K.featuredDanmakuScale),
    min: 0.5,
    max: 2.5,
  ),
  sliderSetting(
    title: tr('pages.setting.models.dm_settings.title_bcaae0a9'),
    key: K.danmakuFontWeight,
    read: () => Pref.danmakuFontWeight,
    min: 0,
    max: 8,
    onSaved: (value) => DanmakuOptions.danmakuFontWeight = value.toInt(),
  ),
  sliderSetting(
    title: tr('pages.setting.models.dm_settings.title_423497f0'),
    key: K.danmakuStrokeWidth,
    read: () => Pref.danmakuStrokeWidth,
    min: 0,
    max: 5,
    onSaved: (value) => DanmakuOptions.danmakuStrokeWidth = value.toDouble(),
  ),
  sliderSetting(
    title: tr('pages.setting.models.dm_settings.title_6cb98144'),
    key: K.danmakuDuration,
    read: () => Pref.danmakuDuration,
    min: 1,
    max: 50,
    onSaved: (value) => DanmakuOptions.danmakuDuration = value.toDouble(),
  ),
  sliderSetting(
    title: tr('pages.setting.models.dm_settings.title_96221278'),
    key: K.danmakuStaticDuration,
    read: () => Pref.danmakuStaticDuration,
    min: 1,
    max: 50,
    onSaved: (value) => DanmakuOptions.danmakuStaticDuration = value.toDouble(),
  ),
  sliderSetting(
    title: tr('pages.setting.models.dm_settings.title_d1e24601'),
    key: K.danmakuWeight,
    read: () => Pref.danmakuWeight,
    min: 0,
    max: 11,
    onSaved: (value) => DanmakuOptions.danmakuWeight = value.toInt(),
  ),

  SwitchModel(
    title: tr('pages.setting.models.dm_settings.title_ecb5e756'),
    subtitle: tr('pages.setting.models.dm_settings.subtitle_16f5dfa1'),
    leading: const Icon(CustomIcons.dm_settings),
    setKey: SettingBoxKey.enableShowDanmaku,
    defaultVal: true,
  ),
  SwitchModel(
    title: tr('pages.setting.models.dm_settings.title_6a8913d2'),
    subtitle: tr('pages.setting.models.dm_settings.subtitle_cb22cb3d'),
    leading: const Icon(Icons.person_off_outlined),
    setKey: SettingBoxKey.enableDanmakuMask,
    defaultVal: false,
  ),
  if (PlatformUtils.isMobile)
    SwitchModel(
      title: tr('pages.setting.models.dm_settings.title_9bbd8f6e'),
      subtitle: tr('pages.setting.models.dm_settings.subtitle_391cbae5'),
      leading: const Icon(Icons.touch_app_outlined),
      setKey: SettingBoxKey.enableTapDm,
      defaultVal: true,
    ),
  NormalModel(
    title: tr('pages.setting.models.dm_settings.title_ffcef9ad'),
    subtitle: tr('pages.setting.models.dm_settings.subtitle_91e20991'),
    leading: const Icon(CustomIcons.dm_settings),
    getTrailing: (theme) => Text(
      Pref.danmakuLineHeight.toString(),
      style: theme.textTheme.titleSmall,
    ),
    onTap: _showDmHeightDialog,
  ),
  SwitchModel(
    title: tr('pages.setting.models.dm_settings.title_1fe4c1a1'),
    leading: const Icon(MdiIcons.gradientHorizontal),
    setKey: SettingBoxKey.showVipDanmaku,
    defaultVal: true,
  ),
  NormalModel(
    title: tr('pages.setting.models.dm_settings.title_19549363'),
    getSubtitle: () {
      final enabled = Pref.mergeDanmaku;
      if (!enabled) {
        return tr('pages.setting.models.dm_settings.getsubtitle_6744b4c6');
      }
      final window = Pref.mergeDanmakuWindowSeconds;
      final crossMode = Pref.mergeDanmakuCrossMode
          ? tr('pages.setting.models.dm_settings.crossmode_a19af5dc')
          : tr('pages.setting.models.dm_settings.crossmode_cb254e39');
      final enlarge = Pref.danmakuEnlarge
          ? tr('pages.setting.models.dm_settings.enlarge_4ec74882', [
              Pref.danmakuEnlargeThreshold,
            ])
          : tr('pages.setting.models.dm_settings.enlarge_e517727b');
      return tr('pages.setting.models.dm_settings.getsubtitle_7afa7ec9', [
        window,
        crossMode,
        enlarge,
      ]);
    },
    leading: const Icon(Icons.merge),
    onTap: (context, setState) async {
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const DanmakuMergeSettingPage(),
        ),
      );
      setState();
    },
  ),
  NormalModel(
    title: tr('pages.setting.models.dm_settings.title_16d3d3be'),
    leading: const Icon(Icons.show_chart),
    getSubtitle: () => tr(
      'pages.setting.models.dm_settings.getsubtitle_82d489ea',
      [Pref.dmChartSource.label],
    ),
    onTap: _showDmChartSourceDialog,
  ),
];

void _showDmHeightDialog(BuildContext context, VoidCallback setState) {
  String danmakuLineHeight = Pref.danmakuLineHeight.toString();
  showAppDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('pages.setting.models.dm_settings.text_ffcef9ad')),
      content: TextFormField(
        autofocus: true,
        initialValue: danmakuLineHeight,
        keyboardType: const .numberWithOptions(decimal: true),
        onChanged: (value) => danmakuLineHeight = value,
        inputFormatters: FilteringText.decimal,
      ),
      actions: [
        TextButton(
          onPressed: () => finishRoute(context),
          child: Text(
            tr('pages.setting.models.dm_settings.text_2cd0f3be'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
        TextButton(
          onPressed: () async {
            try {
              final val = max(
                1.0,
                double.parse(danmakuLineHeight).toPrecision(1),
              );
              finishRoute(context);
              await prefs.write(K.danmakuLineHeight.to(val));
              setState();
            } catch (e) {
              SmartDialog.showToast(e.toString());
            }
          },
          child: Text(tr('pages.setting.models.dm_settings.text_fac2a67a')),
        ),
      ],
    ),
  );
}

Future<void> _showDmChartSourceDialog(
  BuildContext context,
  VoidCallback setState,
) async {
  final res = await showAppDialog<DmChartSource>(
    context: context,
    builder: (context) => SelectDialog<DmChartSource>(
      title: tr('pages.setting.models.dm_settings.title_16d3d3be'),
      value: Pref.dmChartSource,
      values: DmChartSource.values.map((e) => (e, e.label)).toList(),
      subtitleBuilder: (context, index, value) => Text(
        DmChartSource.values[index].desc,
        style: TextTheme.of(context).bodySmall,
      ),
    ),
  );
  if (res != null) {
    await prefs.write(K.dmChartSource.to(res.index));
    setState();
  }
}

Future<void> _showBlockTypes(
  BuildContext context,
  VoidCallback setState,
) async {
  final types = await showAppDialog<Set<int>>(
    context: context,
    builder: (_) => MultiSelectDialog<int>(
      initValues: DanmakuOptions.blockTypes,
      title: tr('pages.setting.models.dm_settings.title_0f19adad'),
      values: {
        2: tr('danmaku.scroll'),
        5: tr('danmaku.top'),
        4: tr('danmaku.bottom'),
        6: tr('danmaku.color'),
        7: tr('danmaku.advanced'),
      },
    ),
  );
  if (types == null) return;
  DanmakuOptions.blockTypes
    ..clear()
    ..addAll(types);
  DanmakuOptions.blockColorful = types.contains(6);
  await prefs.write(K.danmakuBlockType.to(types.toList()));
}
