import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/video_sheet.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/danmaku/data/source.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/pages/danmaku/mask/controller.dart';
import 'package:pilinarafuture/pages/setting/pages/danmaku_merge_setting.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/widgets/menu_row.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/utils/danmaku_options.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/danmaku/session.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/extension/num_ext.dart';
import 'package:pilinarafuture/utils/utils.dart';

mixin HeaderMixin<T extends StatefulWidget> on State<T> {
  PlPlayerController get plPlayerController;

  bool get isFullScreen => plPlayerController.isFullScreen.value;

  ThemeData? get theme {
    if (plPlayerController.darkVideoPage) {
      return appTheme.darkTheme;
    }
    return null;
  }

  Future<void>? showBottomSheet(
    StatefulWidgetBuilder builder, {
    ValueGetter<EdgeInsets>? padding,
  }) {
    final theme = this.theme;
    return showVideoBottomSheet(
      context,
      maxWidth: 512,
      padding: padding,
      child: theme != null
          ? Theme(
              data: theme,
              child: StatefulBuilder(builder: builder),
            )
          : StatefulBuilder(builder: builder),
    );
  }

  Widget resetBtn(ThemeData theme, Object def, VoidCallback onPressed) {
    return iconButton(
      tooltip: tr('pages.video.widgets.header_mixin.tooltip_52abe4a1', [def]),
      icon: const Icon(Icons.refresh),
      onPressed: onPressed,
      iconColor: theme.colorScheme.outline,
      size: 24,
      iconSize: 24,
    );
  }

  /// 弹幕功能
  void showSetDanmaku({
    bool isLive = false,
    String? title,
    String? part,
    DanmakuMaskController? maskController,
  }) {
    // 屏蔽类型
    final blockTypesList = [
      (value: 2, label: tr('pages.video.widgets.header_mixin.label_34dedaff')),
      (value: 5, label: tr('pages.video.widgets.header_mixin.label_6f2a4a02')),
      (value: 4, label: tr('pages.video.widgets.header_mixin.label_3f049887')),
      (value: 6, label: tr('pages.video.widgets.header_mixin.label_db57813f')),
      (value: 7, label: tr('pages.video.widgets.header_mixin.label_d6e61888')),
    ];

    final isFullScreen = this.isFullScreen;

    showBottomSheet((context, setState) {
      final theme = Theme.of(context);

      void setOptions() {
        plPlayerController.fullDanmakuSettings.value++;
        plPlayerController.danmakuController?.updateOption(
          DanmakuOptions.get(
            notFullscreen: !isFullScreen,
            speed: plPlayerController.playbackSpeed,
          ),
        );
      }

      const EdgeInsets sliderPadding = .symmetric(vertical: 16);

      final sliderTheme = SliderThemeData(
        trackHeight: 10,
        padding: const .symmetric(horizontal: 6),
        trackShape: const MSliderTrackShape(),
        thumbColor: theme.colorScheme.primary,
        activeTrackColor: theme.colorScheme.primary,
        inactiveTrackColor: theme.colorScheme.onInverseSurface,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
      );

      void updateLineHeight(double val) {
        DanmakuOptions.danmakuLineHeight = val.toPrecision(1);
        setState(() {});
        setOptions();
      }

      void updateDuration(double val) {
        DanmakuOptions.danmakuDuration = val.toPrecision(1);
        setState(() {});
        setOptions();
      }

      void updateStaticDuration(double val) {
        DanmakuOptions.danmakuStaticDuration = val.toPrecision(1);
        setState(() {});
        setOptions();
      }

      void updateFontSizeFS(double val) {
        DanmakuOptions.danmakuFontScaleFS = val.toPrecision(2);
        setState(() {});
        if (isFullScreen) {
          setOptions();
        }
      }

      void updateFontSize(double val) {
        DanmakuOptions.danmakuFontScale = val.toPrecision(2);
        setState(() {});
        if (!isFullScreen) {
          setOptions();
        }
      }

      void updateStrokeWidth(double val) {
        DanmakuOptions.danmakuStrokeWidth = val;
        setState(() {});
        setOptions();
      }

      void updateFontWeight(double val) {
        DanmakuOptions.danmakuFontWeight = val.toInt();
        setState(() {});
        setOptions();
      }

      void updateOpacity(double val) {
        plPlayerController.danmakuOpacity.value = val.toPrecision(2);
        setState(() {});
      }

      void updateShowArea(double val) {
        DanmakuOptions.danmakuShowArea = val.toPrecision(1);
        setState(() {});
        setOptions();
      }

      void updateDanmakuWeight(double val) {
        DanmakuOptions.danmakuWeight = val.toInt();
        setState(() {});
      }

      void onUpdateBlockType(int blockType, bool blocked) {
        if (blocked) {
          DanmakuOptions.blockTypes.remove(blockType);
        } else {
          DanmakuOptions.blockTypes.add(blockType);
        }
        DanmakuOptions.blockColorful = DanmakuOptions.blockTypes.contains(6);
        setState(() {});
        setOptions();
      }

      return Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          clipBehavior: Clip.hardEdge,
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: SliderTheme(
              data: sliderTheme,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  SizedBox(
                    height: 45,
                    child: Center(
                      child: Text(
                        tr('pages.video.widgets.header_mixin.text_316cf8c1'),
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!isLive) ...[
                    Text(
                      tr('pages.video.widgets.header_mixin.text_41bc821a', [
                        DanmakuOptions.danmakuWeight,
                      ]),
                    ),
                    Padding(
                      padding: sliderPadding,
                      child: Slider(
                        min: 0,
                        max: 11,
                        value: DanmakuOptions.danmakuWeight.toDouble(),
                        divisions: 11,
                        label: DanmakuOptions.danmakuWeight.toString(),
                        onChanged: updateDanmakuWeight,
                      ),
                    ),
                    _buildDanmakuRuleSetting(
                      context,
                      theme,
                      (value) => setState(() {
                        DanmakuOptions.danmakuFilterEnabled = value;
                      }),
                    ),
                    _danmakuSettingRow(
                      theme,
                      title: tr(
                        'pages.setting.models.dm_settings.title_19549363',
                      ),
                      subtitle: tr(
                        'pages.setting.pages.danmaku_merge_setting.text_ae696ac7',
                      ),
                      switchLabel: tr(
                        'pages.setting.pages.danmaku_merge_setting.text_abf66676',
                      ),
                      enabled: prefs.read(K.mergeDanmaku),
                      onChanged: (value) {
                        prefs.write(K.mergeDanmaku.to(value));
                        plPlayerController.danmakuMergeRevision.value++;
                        setState(() {});
                      },
                      onTap: () async {
                        final before = DanmakuMergeSettingPage.snapshot();
                        await Navigator.of(context).push<void>(
                          MaterialPageRoute(
                            builder: (_) => const DanmakuMergeSettingPage(),
                          ),
                        );
                        if (context.mounted &&
                            !listEquals(
                              before,
                              DanmakuMergeSettingPage.snapshot(),
                            )) {
                          plPlayerController.danmakuMergeRevision.value++;
                          setState(() {});
                        }
                      },
                    ),
                  ],
                  Text(tr('pages.video.widgets.header_mixin.text_a0630813')),
                  SingleChildScrollView(
                    scrollDirection: .horizontal,
                    padding: const .symmetric(vertical: 10),
                    child: Row(
                      spacing: 10,
                      children: blockTypesList.map((e) {
                        final blocked = DanmakuOptions.blockTypes.contains(
                          e.value,
                        );
                        return ActionRowLineItem(
                          onTap: () => onUpdateBlockType(e.value, blocked),
                          text: e.label,
                          selectStatus: blocked,
                        );
                      }).toList(),
                    ),
                  ),
                  Text(tr('pages.video.widgets.header_mixin.text_d2909f16')),
                  SingleChildScrollView(
                    scrollDirection: .horizontal,
                    padding: const .symmetric(vertical: 10),
                    child: Row(
                      spacing: 10,
                      children: [
                        if (maskController != null && maskController.available)
                          ActionRowLineItem(
                            selectStatus: maskController.enabled,
                            onTap: () {
                              maskController.setEnabled(
                                !maskController.enabled,
                                plPlayerController.positionInMilliseconds,
                              );
                              setState(() {});
                            },
                            text: tr(
                              'pages.video.widgets.header_mixin.text_6a8913d2',
                            ),
                          ),
                        ActionRowLineItem(
                          selectStatus: DanmakuOptions.danmakuMassiveMode,
                          onTap: () {
                            DanmakuOptions.danmakuMassiveMode =
                                !DanmakuOptions.danmakuMassiveMode;
                            setState(() {});
                            setOptions();
                          },
                          text: tr(
                            'pages.video.widgets.header_mixin.text_df761931',
                          ),
                        ),
                        ActionRowLineItem(
                          selectStatus: DanmakuOptions.danmakuStatic2Scroll,
                          onTap: () {
                            DanmakuOptions.danmakuStatic2Scroll =
                                !DanmakuOptions.danmakuStatic2Scroll;
                            setState(() {});
                            setOptions();
                          },
                          text: tr(
                            'pages.video.widgets.header_mixin.text_0da530fe',
                          ),
                        ),
                        if (!isLive)
                          ActionRowLineItem(
                            selectStatus: !DanmakuOptions.enableSmallDanmaku,
                            onTap: () {
                              DanmakuOptions.enableSmallDanmaku =
                                  !DanmakuOptions.enableSmallDanmaku;
                              setState(() {});
                              setOptions();
                            },
                            text: tr(
                              'pages.setting.models.dm_settings.small',
                            ),
                          ),
                        ActionRowLineItem(
                          selectStatus: DanmakuOptions.danmakuFixedV,
                          onTap: () {
                            DanmakuOptions.danmakuFixedV =
                                !DanmakuOptions.danmakuFixedV;
                            setState(() {});
                            setOptions();
                          },
                          text: tr(
                            'pages.video.widgets.header_mixin.text_a00f69bd',
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('pages.video.widgets.header_mixin.text_55058424', [
                          (DanmakuOptions.danmakuShowArea * 100)
                              .toStringAsFixed(1),
                        ]),
                      ),
                      resetBtn(theme, '50.0%', () => updateShowArea(0.5)),
                    ],
                  ),
                  Padding(
                    padding: sliderPadding,
                    child: Slider(
                      min: 0.1,
                      max: 1,
                      value: DanmakuOptions.danmakuShowArea,
                      divisions: 9,
                      label: '${DanmakuOptions.danmakuShowArea * 100}%',
                      onChanged: updateShowArea,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('pages.video.widgets.header_mixin.text_be8fe440', [
                          (plPlayerController.danmakuOpacity.value * 100)
                              .toStringAsFixed(1),
                        ]),
                      ),
                      resetBtn(theme, '100.0%', () => updateOpacity(1.0)),
                    ],
                  ),
                  Padding(
                    padding: sliderPadding,
                    child: Slider(
                      min: 0,
                      max: 1,
                      value: plPlayerController.danmakuOpacity.value,
                      divisions: 100,
                      label:
                          '${(plPlayerController.danmakuOpacity.value * 100).toStringAsFixed(1)}%',
                      onChanged: updateOpacity,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('pages.video.widgets.header_mixin.text_6df81751', [
                          DanmakuOptions.danmakuFontWeight + 1,
                        ]),
                      ),
                      resetBtn(theme, 6, () => updateFontWeight(5)),
                    ],
                  ),
                  Padding(
                    padding: sliderPadding,
                    child: Slider(
                      min: 0,
                      max: 8,
                      value: DanmakuOptions.danmakuFontWeight.toDouble(),
                      divisions: 8,
                      label: '${DanmakuOptions.danmakuFontWeight + 1}',
                      onChanged: updateFontWeight,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('pages.video.widgets.header_mixin.text_a46d18a9', [
                          DanmakuOptions.danmakuStrokeWidth,
                        ]),
                      ),
                      resetBtn(theme, 1.5, () => updateStrokeWidth(1.5)),
                    ],
                  ),
                  Padding(
                    padding: sliderPadding,
                    child: Slider(
                      min: 0,
                      max: 5,
                      value: DanmakuOptions.danmakuStrokeWidth,
                      divisions: 10,
                      label: DanmakuOptions.danmakuStrokeWidth.toString(),
                      onChanged: updateStrokeWidth,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('pages.video.widgets.header_mixin.text_2ea1777a', [
                          (DanmakuOptions.danmakuFontScale * 100)
                              .toStringAsFixed(1),
                        ]),
                      ),
                      resetBtn(theme, '100.0%', () => updateFontSize(1.0)),
                    ],
                  ),
                  Padding(
                    padding: sliderPadding,
                    child: Slider(
                      min: 0.5,
                      max: 2.5,
                      value: DanmakuOptions.danmakuFontScale,
                      divisions: 200,
                      label:
                          '${(DanmakuOptions.danmakuFontScale * 100).toStringAsFixed(1)}%',
                      onChanged: updateFontSize,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('pages.video.widgets.header_mixin.text_1cc0d46b', [
                          (DanmakuOptions.danmakuFontScaleFS * 100)
                              .toStringAsFixed(1),
                        ]),
                      ),
                      resetBtn(theme, '120.0%', () => updateFontSizeFS(1.2)),
                    ],
                  ),
                  Padding(
                    padding: sliderPadding,
                    child: Slider(
                      min: 0.5,
                      max: 2.5,
                      value: DanmakuOptions.danmakuFontScaleFS,
                      divisions: 200,
                      label:
                          '${(DanmakuOptions.danmakuFontScaleFS * 100).toStringAsFixed(1)}%',
                      onChanged: updateFontSizeFS,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('pages.video.widgets.header_mixin.text_aaa3e263', [
                          DanmakuOptions.danmakuDuration,
                        ]),
                      ),
                      resetBtn(theme, 7.0, () => updateDuration(7.0)),
                    ],
                  ),
                  Padding(
                    padding: sliderPadding,
                    child: Slider(
                      min: 1,
                      max: 50,
                      value: DanmakuOptions.danmakuDuration,
                      divisions: 49,
                      label: DanmakuOptions.danmakuDuration.toString(),
                      onChanged: updateDuration,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('pages.video.widgets.header_mixin.text_18772150', [
                          DanmakuOptions.danmakuStaticDuration,
                        ]),
                      ),
                      resetBtn(theme, 4.0, () => updateStaticDuration(4.0)),
                    ],
                  ),
                  Padding(
                    padding: sliderPadding,
                    child: Slider(
                      min: 1,
                      max: 50,
                      value: DanmakuOptions.danmakuStaticDuration,
                      divisions: 49,
                      label: DanmakuOptions.danmakuStaticDuration.toString(),
                      onChanged: updateStaticDuration,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('pages.video.widgets.header_mixin.text_be454a1e', [
                          DanmakuOptions.danmakuLineHeight,
                        ]),
                      ),
                      resetBtn(theme, 1.6, () => updateLineHeight(1.6)),
                    ],
                  ),
                  Padding(
                    padding: sliderPadding,
                    child: Slider(
                      min: 1.0,
                      max: 3.0,
                      value: DanmakuOptions.danmakuLineHeight,
                      onChanged: updateLineHeight,
                    ),
                  ),
                  if (!isLive) ...[
                    SignalBuilder(
                      builder: (_) => SwitchListTile(
                        title: Text(
                          tr('pages.video.widgets.header_mixin.text_24dd5d06'),
                        ),
                        value: plPlayerController.fullDanmaku.value,
                        onChanged: (value) {
                          plPlayerController.fullDanmaku.value = value;
                          prefs.write(K.fullDanmaku.to(value));
                        },
                      ),
                    ),
                    if (plPlayerController.cid case final cid?)
                      ListTile(
                        leading: const Icon(Icons.download_outlined),
                        title: Text(
                          tr('pages.video.widgets.header_mixin.text_e176ef9d'),
                        ),
                        onTap: () async {
                          final queue = archiveSession.current;
                          if (queue == null) {
                            SmartDialog.showToast(
                              tr(
                                'pages.video.widgets.header_mixin.showtoast_fc47879a',
                              ),
                            );
                            return;
                          }
                          final source = plPlayerController.isFileSource
                              ? plPlayerController.dataSource
                              : null;
                          await queue.enqueue(
                            cid,
                            title ?? 'CID $cid',
                            part ?? '',
                          );
                          collectCachedSegments(
                            plPlayerController.segments,
                            cid,
                            source,
                          ).catchError(Utils.reportError);
                          if (!context.mounted) return;
                          finishRoute(context);
                          nav.open(
                            RouteId.danmakuArchive,
                            parameters: {'cid': '$cid'},
                          );
                        },
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    })?.whenComplete(
      () => DanmakuOptions.save(plPlayerController.danmakuOpacity.value),
    );
  }

  Widget _buildDanmakuRuleSetting(
    BuildContext sheet,
    ThemeData theme,
    ValueChanged<bool> onChanged,
  ) {
    final enabled = DanmakuOptions.danmakuFilterEnabled;
    final count = plPlayerController.filters.count;
    final subtitle = count == 0
        ? tr('pages.video.widgets.header_mixin.subtitle_f24800f1')
        : tr('pages.video.widgets.header_mixin.subtitle_8347219d', [
            enabled
                ? tr('pages.video.widgets.header_mixin.argument_dfb80223')
                : tr('pages.video.widgets.header_mixin.argument_eb0c326b'),
            count,
          ]);
    return _danmakuSettingRow(
      theme,
      title: tr('pages.video.widgets.header_mixin.text_574ee4fb'),
      subtitle: subtitle,
      switchLabel: tr('pages.video.widgets.header_mixin.label_a1f7f01a'),
      enabled: enabled,
      onChanged: onChanged,
      onTap: () {
        if (!finishRoute(sheet)) return;
        nav.open(RouteId.danmakuBlock, arguments: plPlayerController);
      },
    );
  }

  Widget _danmakuSettingRow(
    ThemeData theme, {
    required String title,
    required String subtitle,
    required String switchLabel,
    required bool enabled,
    required ValueChanged<bool> onChanged,
    required VoidCallback onTap,
  }) {
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 72),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 10, 12, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ExcludeSemantics(
                        child: Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 1,
            height: 28,
            child: ColoredBox(color: colors.outlineVariant),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Semantics(
              label: switchLabel,
              child: Switch(
                value: enabled,
                materialTapTargetSize: MaterialTapTargetSize.padded,
                padding: EdgeInsets.zero,
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 视频参数（画面 + 音频延迟）
  void showVideoPictureParameters() {
    final parameters = [
      (
        property: tr('pages.video.widgets.header_mixin.property_aa6ed6c9'),
        label: tr('pages.video.widgets.header_mixin.label_8e2f643a'),
      ),
      (
        property: tr('pages.video.widgets.header_mixin.property_3426125b'),
        label: tr('pages.video.widgets.header_mixin.label_4cbc7532'),
      ),
      (
        property: tr('pages.video.widgets.header_mixin.property_77ad8d9c'),
        label: tr('pages.video.widgets.header_mixin.label_762f17e2'),
      ),
      (
        property: tr('pages.video.widgets.header_mixin.property_be9d587d'),
        label: tr('pages.video.widgets.header_mixin.label_a625ff0e'),
      ),
      (
        property: tr('pages.video.widgets.header_mixin.property_1049f7ce'),
        label: tr('pages.video.widgets.header_mixin.label_3ff6d1c0'),
      ),
    ];

    showBottomSheet((context, setState) {
      final theme = Theme.of(context);
      final sliderTheme = SliderThemeData(
        trackHeight: 10,
        padding: const .symmetric(horizontal: 6),
        trackShape: const MSliderTrackShape(),
        thumbColor: theme.colorScheme.primary,
        activeTrackColor: theme.colorScheme.primary,
        inactiveTrackColor: theme.colorScheme.onInverseSurface,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
        tickMarkShape: SliderTickMarkShape.noTickMark,
      );

      void update(String property, double value) {
        plPlayerController.setVideoPictureParameter(property, value);
        setState(() {});
      }

      Widget buildParameter({
        required String property,
        required String label,
        required int value,
      }) {
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('$label ${value > 0 ? '+' : ''}$value'),
                resetBtn(theme, 0, () {
                  plPlayerController.resetVideoPictureParameter(property);
                  setState(() {});
                }),
              ],
            ),
            Padding(
              padding: const .symmetric(vertical: 16),
              child: Slider(
                min: PlPlayerController.videoPictureParameterMin.toDouble(),
                max: PlPlayerController.videoPictureParameterMax.toDouble(),
                divisions: 200,
                value: value.toDouble(),
                label: value > 0 ? '+$value' : '$value',
                onChanged: (value) => update(property, value),
              ),
            ),
          ],
        );
      }

      Widget buildAudioDelay(int value) {
        return Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr('pages.video.widgets.header_mixin.text_baec0aa0', [
                    value > 0 ? '+' : '',
                    value,
                  ]),
                ),
                resetBtn(theme, 0, () {
                  plPlayerController.resetAudioDelay();
                  setState(() {});
                }),
              ],
            ),
            Padding(
              padding: const .symmetric(vertical: 16),
              child: Slider(
                min: PlPlayerController.audioDelayMin.toDouble(),
                max: PlPlayerController.audioDelayMax.toDouble(),
                divisions:
                    (PlPlayerController.audioDelayMax -
                        PlPlayerController.audioDelayMin) ~/
                    PlPlayerController.audioDelayStep,
                value: value.toDouble(),
                label: value > 0 ? '+$value ms' : '$value ms',
                onChanged: (value) {
                  plPlayerController.setAudioDelay(value.round());
                  setState(() {});
                },
              ),
            ),
          ],
        );
      }

      final values = {
        'brightness': plPlayerController.videoBrightness.value,
        'contrast': plPlayerController.videoContrast.value,
        'saturation': plPlayerController.videoSaturation.value,
        'gamma': plPlayerController.videoGamma.value,
        'hue': plPlayerController.videoHue.value,
      };
      final allDefault =
          values.values.every((value) => value == 0) &&
          plPlayerController.audioDelayMs.value == 0;

      return Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          clipBehavior: Clip.hardEdge,
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: SliderTheme(
              data: sliderTheme,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  SizedBox(
                    height: 45,
                    child: Row(
                      children: [
                        Expanded(
                          child: Center(
                            child: Text(
                              tr(
                                'pages.video.widgets.header_mixin.text_9f1e237d',
                              ),
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                        ),
                        iconButton(
                          tooltip: tr(
                            'pages.video.widgets.header_mixin.tooltip_6baa0e73',
                          ),
                          icon: const Icon(Icons.refresh),
                          onPressed: allDefault
                              ? null
                              : () {
                                  plPlayerController
                                      .resetAllVideoPictureParameters();
                                  setState(() {});
                                },
                          iconColor: theme.colorScheme.outline,
                          size: 24,
                          iconSize: 24,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...parameters.map(
                    (parameter) => buildParameter(
                      property: parameter.property,
                      label: parameter.label,
                      value: values[parameter.property]!,
                    ),
                  ),
                  buildAudioDelay(plPlayerController.audioDelayMs.value),
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      tr('pages.video.widgets.header_mixin.text_ca615436'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 14),
                    child: Text(
                      tr('pages.video.widgets.header_mixin.text_8fc169f9'),
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    })?.whenComplete(plPlayerController.persistVideoPictureSettings);
  }

  /// 音量均衡（BewlyCat 风格跨视频对齐 + LRA 自适应动态平滑 + 防爆音限制）
  void showLoudnessBalanceSheet() {
    showBottomSheet((context, setState) {
      final theme = Theme.of(context);
      final sliderTheme = SliderThemeData(
        trackHeight: 10,
        padding: const .symmetric(horizontal: 6),
        trackShape: const MSliderTrackShape(),
        thumbColor: theme.colorScheme.primary,
        activeTrackColor: theme.colorScheme.primary,
        inactiveTrackColor: theme.colorScheme.onInverseSurface,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.0),
        tickMarkShape: SliderTickMarkShape.noTickMark,
      );

      return Padding(
        padding: const EdgeInsets.all(12),
        child: Material(
          clipBehavior: Clip.hardEdge,
          color: theme.colorScheme.surface,
          borderRadius: const BorderRadius.all(Radius.circular(12)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: SliderTheme(
              data: sliderTheme,
              child: SignalBuilder(
                builder: (_) {
                  final mode = plPlayerController.audioNormalizationMode.value;
                  final enabled = plPlayerController.enableAudioNormalization;
                  final isBewlyMode =
                      !enabled || mode == AudioNormalization.bewlyCode;
                  final targetLufs = plPlayerController.loudnessTarget.value;
                  final strength = plPlayerController.loudnessStrength.value;
                  final summary = plPlayerController.loudnessActiveSummary;
                  final isAllDefault =
                      mode == AudioNormalization.bewlyCode &&
                      targetLufs == AudioNormalization.defaultTargetLufs &&
                      strength == AudioNormalization.defaultStrength;

                  return ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      SizedBox(
                        height: 45,
                        child: Row(
                          children: [
                            iconButton(
                              tooltip: tr(
                                'pages.video.widgets.header_mixin.tooltip_4358ed37',
                              ),
                              icon: const Icon(Icons.settings_outlined),
                              onPressed: () {
                                finishRoute(context);
                                nav.open(RouteId.loudnessSetting);
                              },
                              iconColor: theme.colorScheme.outline,
                              size: 24,
                              iconSize: 20,
                            ),
                            Expanded(
                              child: Center(
                                child: Text(
                                  tr(
                                    'pages.video.widgets.header_mixin.text_5431dc7b',
                                  ),
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                            ),
                            iconButton(
                              tooltip: tr(
                                'pages.video.widgets.header_mixin.tooltip_ba2e93e7',
                              ),
                              icon: const Icon(Icons.refresh),
                              onPressed: isAllDefault
                                  ? null
                                  : () {
                                      plPlayerController
                                          .resetLoudnessSettings();
                                      setState(() {});
                                    },
                              iconColor: theme.colorScheme.outline,
                              size: 24,
                              iconSize: 24,
                            ),
                          ],
                        ),
                      ),
                      SwitchListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          tr('pages.video.widgets.header_mixin.text_8f7179f4'),
                          style: const TextStyle(fontSize: 14),
                        ),
                        subtitle: Text(
                          summary.shortStatusText,
                          style: TextStyle(
                            fontSize: 12,
                            color: summary.enabled
                                ? theme.colorScheme.primary
                                : theme.colorScheme.outline,
                          ),
                        ),
                        value: enabled,
                        onChanged: (value) {
                          plPlayerController.toggleLoudnessBalance(value);
                          setState(() {});
                        },
                      ),
                      const SizedBox(height: 8),
                      if (!isBewlyMode)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  tr(
                                    'pages.video.widgets.header_mixin.text_304f1135',
                                    [
                                      AudioNormalization.getTitleFromConfig(
                                        mode,
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  plPlayerController.setAudioNormalizationMode(
                                    AudioNormalization.bewlyCode,
                                  );
                                  setState(() {});
                                },
                                child: Text(
                                  tr(
                                    'pages.video.widgets.header_mixin.text_14a73f42',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr(
                                'pages.video.widgets.header_mixin.text_88e3a447',
                                [targetLufs],
                              ),
                            ),
                            resetBtn(
                              theme,
                              '${AudioNormalization.defaultTargetLufs} LUFS',
                              () {
                                plPlayerController.resetLoudnessTarget();
                                setState(() {});
                              },
                            ),
                          ],
                        ),
                        Padding(
                          padding: const .symmetric(vertical: 14),
                          child: Slider(
                            min: AudioNormalization.minTargetLufs.toDouble(),
                            max: AudioNormalization.maxTargetLufs.toDouble(),
                            divisions:
                                AudioNormalization.maxTargetLufs -
                                AudioNormalization.minTargetLufs,
                            value: targetLufs.toDouble(),
                            label: '$targetLufs LUFS',
                            onChanged: (value) {
                              plPlayerController.setLoudnessTarget(value);
                              setState(() {});
                            },
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr(
                                'pages.video.widgets.header_mixin.text_c21ce017',
                                [strength],
                              ),
                            ),
                            resetBtn(
                              theme,
                              '${AudioNormalization.defaultStrength}%',
                              () {
                                plPlayerController.resetLoudnessStrength();
                                setState(() {});
                              },
                            ),
                          ],
                        ),
                        Padding(
                          padding: const .symmetric(vertical: 14),
                          child: Slider(
                            min: AudioNormalization.minStrength.toDouble(),
                            max: AudioNormalization.maxStrength.toDouble(),
                            divisions: 20,
                            value: strength.toDouble(),
                            label: '$strength%',
                            onChanged: (value) {
                              plPlayerController.setLoudnessStrength(value);
                              setState(() {});
                            },
                          ),
                        ),
                      ],
                      Padding(
                        padding: const EdgeInsets.only(top: 4, bottom: 14),
                        child: Text(
                          tr('pages.video.widgets.header_mixin.text_a8da4296'),
                          style: TextStyle(
                            fontSize: 12,
                            color: theme.colorScheme.outline,
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      );
    })?.whenComplete(plPlayerController.persistLoudnessSettings);
  }
}

class MSliderTrackShape extends RoundedRectSliderTrackShape {
  const MSliderTrackShape();

  @override
  Rect getPreferredRect({
    required RenderBox parentBox,
    Offset offset = Offset.zero,
    SliderThemeData? sliderTheme,
    bool isEnabled = false,
    bool isDiscrete = false,
  }) {
    const double trackHeight = 3;
    final double trackLeft = offset.dx;
    final double trackTop =
        offset.dy + (parentBox.size.height - trackHeight) / 2;
    final double trackWidth = parentBox.size.width;
    return Rect.fromLTWH(trackLeft, trackTop, trackWidth, trackHeight);
  }
}
