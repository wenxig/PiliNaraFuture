import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart' hide PopupMenuItemSelected;

import 'package:pilinarafuture/design/list_editor_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/keyword_patterns.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/enum_with_label.dart';
import 'package:pilinarafuture/pages/setting/widgets/normal_item.dart';
import 'package:pilinarafuture/pages/setting/widgets/popup_item.dart';
import 'package:pilinarafuture/pages/setting/widgets/select_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/slider_dialog.dart';
import 'package:pilinarafuture/pages/setting/widgets/switch_item.dart';
import 'package:pilinarafuture/settings/settings.dart';

@immutable
sealed class SettingsModel {
  final String? subtitle;
  final Widget? leading;
  final EdgeInsetsGeometry? contentPadding;
  final TextStyle? titleStyle;

  String? get title;
  Widget get widget;
  String get effectiveTitle;
  String? get effectiveSubtitle;

  const SettingsModel({
    this.subtitle,
    this.leading,
    this.contentPadding,
    this.titleStyle,
  });
}

class WidgetModel extends SettingsModel {
  const WidgetModel({
    required this.child,
    this.searchTitle = '',
    this.searchSubtitle,
  });

  final Widget child;
  final String searchTitle;
  final String? searchSubtitle;

  @override
  String? get title => null;

  @override
  String get effectiveTitle => searchTitle;

  @override
  String? get effectiveSubtitle => searchSubtitle;

  @override
  Widget get widget => child;
}

class SplitModel extends SettingsModel {
  const SplitModel({
    super.contentPadding,
    super.titleStyle,
    required this.normalModel,
    required this.switchModel,
  });

  @override
  String? get effectiveSubtitle => normalModel.effectiveSubtitle;

  @override
  String get effectiveTitle => normalModel.effectiveTitle;

  @override
  String? get title => normalModel.title;

  final NormalModel normalModel;

  final SwitchModel switchModel;

  @override
  Widget get widget => SetSwitchItem(
    title: effectiveTitle,
    subtitle: effectiveSubtitle,
    setKey: switchModel.setKey,
    defaultVal: switchModel.defaultVal,
    onChanged: switchModel.onChanged,
    needReboot: switchModel.needReboot,
    leading: normalModel.leading,
    onTap: switchModel.onTap,
    contentPadding: contentPadding,
    titleStyle: titleStyle,
    isSplit: true,
  );
}

class PopupModel<T extends EnumWithLabel> extends SettingsModel {
  const PopupModel({
    required this.title,
    super.leading,
    super.contentPadding,
    super.titleStyle,
    required this.value,
    required this.items,
    required this.onSelected,
  });

  @override
  String? get effectiveSubtitle => null;

  @override
  String get effectiveTitle => title;

  @override
  final String title;

  final ValueGetter<T> value;
  final Iterable<T> items;
  final PopupMenuItemSelected<T> onSelected;

  @override
  Widget get widget => PopupListTile<T>(
    safeArea: false,
    leading: leading,
    title: Text(title),
    value: () {
      final v = value();
      return (v, v.label);
    },
    itemBuilder: (_) => enumItemBuilder(items),
    onSelected: onSelected,
  );
}

class NormalModel extends SettingsModel {
  final String? id;
  @override
  final String? title;
  final ValueGetter<String>? getTitle;
  final ValueGetter<String>? getSubtitle;
  final String Function(BuildContext context)? subtitleOf;
  final Widget Function(ThemeData theme)? getTrailing;
  final void Function(BuildContext context, VoidCallback setState)? onTap;

  const NormalModel({
    super.subtitle,
    super.leading,
    super.contentPadding,
    super.titleStyle,
    this.title,
    this.id,
    this.getTitle,
    this.getSubtitle,
    this.subtitleOf,
    this.getTrailing,
    this.onTap,
  }) : assert(title != null || getTitle != null);

  const NormalModel.split({
    super.subtitle,
    super.leading,
    super.contentPadding,
    super.titleStyle,
    this.title,
    this.id,
    this.getTitle,
    this.getSubtitle,
    this.subtitleOf,
    this.getTrailing,
  }) : onTap = null,
       assert(title != null || getTitle != null);

  @override
  String get effectiveTitle => title ?? getTitle!();
  @override
  String? get effectiveSubtitle => subtitle ?? getSubtitle?.call();

  @override
  Widget get widget => NormalItem(
    title: title,
    getTitle: getTitle,
    subtitle: subtitle,
    getSubtitle: getSubtitle,
    subtitleOf: subtitleOf,
    leading: leading,
    getTrailing: getTrailing,
    onTap: onTap,
    contentPadding: contentPadding,
    titleStyle: titleStyle,
  );
}

class SwitchModel extends SettingsModel {
  final bool inverted;
  @override
  final String? title;
  final String setKey;
  final bool defaultVal;
  final ValueChanged<bool>? onChanged;
  final bool needReboot;
  final void Function(BuildContext context)? onTap;

  const SwitchModel({
    super.subtitle,
    super.leading,
    super.contentPadding,
    super.titleStyle,
    required String this.title,
    required this.setKey,
    this.inverted = false,
    this.defaultVal = false,
    this.onChanged,
    this.needReboot = false,
    this.onTap,
  });

  const SwitchModel.split({
    required this.setKey,
    this.defaultVal = false,
    this.needReboot = false,
    this.onChanged,
    this.onTap,
  }) : inverted = false,
       title = null;

  @override
  String get effectiveTitle => title!;
  @override
  String? get effectiveSubtitle => subtitle;

  @override
  Widget get widget => SetSwitchItem(
    inverted: inverted,
    title: title!,
    subtitle: subtitle,
    setKey: setKey,
    defaultVal: defaultVal,
    onChanged: onChanged,
    needReboot: needReboot,
    leading: leading,
    onTap: onTap,
    contentPadding: contentPadding,
    titleStyle: titleStyle,
  );
}

/// 使用 getListBanWordModel 替代了上游的 getBanWordModel
///
/// 列表项逐个编译为独立正则（见 `KeywordPatterns.compile`），不再拼接成一条
/// pattern，避免 `\N` 反向引用、具名组与非法项在列表项之间相互影响。
SettingsModel getListBanWordModel({
  required String title,
  required TextKey key,
  String? banScope,
}) {
  String readWords() => prefs.read(key);

  return NormalModel(
    id: key.address,
    leading: const Icon(Icons.filter_alt_outlined),
    title: title,
    getSubtitle: () {
      final banWord = readWords();
      if (banWord.isEmpty) {
        return tr('pages.setting.models.model.getsubtitle_934984ed');
      }
      final items = KeywordPatterns.parse(banWord);
      final subtitle = items.isEmpty
          ? tr('pages.setting.models.model.subtitle_934984ed')
          : tr('pages.setting.models.model.subtitle_d30f4d4d', [items.length]);
      // banScope 来自上游，用于在副标题里标注过滤作用域
      if (banScope == null) return subtitle;
      return tr('pages.setting.models.model.getsubtitle_9518097a', [
        banScope,
        subtitle,
      ]);
    },
    onTap: (context, setState) async {
      final result = await showAppDialog<List<String>>(
        context: context,
        builder: (context) {
          return ListEditorDialog(
            title: title,
            initialItems: KeywordPatterns.parse(readWords()),
            hintText: tr('pages.setting.models.model.hinttext_1d288988'),
            itemLabel: tr('pages.setting.models.model.itemlabel_1f7f0db9'),
            // 每项都是独立正则，非法项在编译时会被跳过，在源头拦下
            validator: (value) => KeywordPatterns.isValid(value)
                ? null
                : tr('pages.setting.models.model.validator_4c888103'),
            // 已存的历史项不经过 validator，打开时逐项标记
            patternValidator: KeywordPatterns.isValid,
          );
        },
      );

      if (result != null) {
        if (!await saveLocalChange(
          () => prefs.write(key.to(result.join('\n'))),
        )) {
          return;
        }
        if (context.mounted) setState();
        SmartDialog.showToast(
          tr('pages.setting.models.model.showtoast_1bd91a7d'),
        );
      }
    },
  );
}

/// Creates a list-based UID filter model with user names using ListEditorDialog
///
/// 支持显示用户名的 UID 过滤模型
SettingsModel getListUidWithNameModel({
  required String title,
  required Map<int, String> Function() getUidsMap,
  required Future<void> Function(Map<int, String>) setUidsMap,
  Widget? leading,
  String? emptySubtitle,
  String Function(int count)? countSubtitleBuilder,
}) {
  return NormalModel(
    leading: leading ?? const Icon(Icons.person_off_outlined),
    title: title,
    getSubtitle: () {
      final uidsMap = getUidsMap();
      if (uidsMap.isEmpty) {
        return emptySubtitle ?? tr('setting.list_editor.empty');
      }
      return countSubtitleBuilder?.call(uidsMap.length) ??
          tr('pages.setting.models.model.getsubtitle_cec0ac89', [
            uidsMap.length,
          ]);
    },
    onTap: (context, setState) async {
      final uidsMap = getUidsMap();
      // 将 Map 转换为显示格式："用户名 (UID)"
      final items = uidsMap.entries.map((e) {
        return '${e.value} (${e.key})';
      }).toList();

      final result = await showAppDialog<List<String>>(
        context: context,
        builder: (context) {
          return ListEditorDialog(
            title: title,
            initialItems: items,
            hintText: tr('pages.setting.models.model.hinttext_c4ff9c17'),
            searchHint: tr('sync.findUid'),
            itemLabel: 'UID',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            allowEdit: false,
            validator: (value) {
              if (value.isEmpty) {
                return tr('pages.setting.models.model.validator_c8b1622a');
              }
              final uid = int.tryParse(value);
              if (uid == null) {
                return tr('pages.setting.models.model.validator_23ab6757');
              }
              if (uid <= 0) {
                return tr('pages.setting.models.model.validator_932c58e2');
              }
              return null;
            },
          );
        },
      );

      if (result != null) {
        final newMap = <int, String>{};

        for (final item in result) {
          // 解析格式 "用户名 (UID)" 或纯数字 "UID"
          final match = RegExp(r'(.+?)\s*\((\d+)\)$').firstMatch(item);
          if (match != null) {
            // 格式: "用户名 (UID)"
            final name = match.group(1)?.trim() ?? '';
            final uid = int.tryParse(match.group(2) ?? '');
            if (uid != null && uid > 0) {
              newMap[uid] = name;
            }
          } else {
            // 纯数字格式：新添加的UID
            final uid = int.tryParse(item);
            if (uid != null && uid > 0) {
              newMap[uid] = 'UID:$uid'; // 默认名称
            }
          }
        }

        await setUidsMap(newMap);
        if (!context.mounted) return;
        setState();
        SmartDialog.showToast(
          tr('pages.setting.models.model.showtoast_1bd91a7d'),
        );
      }
    },
  );
}

/// Creates a list-based UID filter model using ListEditorDialog
///
/// 使用 getListUidModel 替代了上游的 getUidModel
SettingsModel getListUidModel({
  required String title,
  required Set<int> Function() getUids,
  required Future<void> Function(Set<int>) setUids,
}) {
  return NormalModel(
    leading: const Icon(Icons.person_off_outlined),
    title: title,
    getSubtitle: () {
      final uids = getUids();
      if (uids.isEmpty) {
        return tr('pages.setting.models.model.getsubtitle_934984ed');
      }
      return tr('pages.setting.models.model.getsubtitle_cec0ac89', [
        uids.length,
      ]);
    },
    onTap: (context, setState) async {
      final uids = getUids();
      final items = uids.map((e) => e.toString()).toList();

      final result = await showAppDialog<List<String>>(
        context: context,
        builder: (context) {
          return ListEditorDialog(
            title: title,
            initialItems: items,
            hintText: tr('pages.setting.models.model.hinttext_c4ff9c17'),
            searchHint: tr('sync.findUid'),
            itemLabel: 'UID',
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            allowEdit: false,
            validator: (value) {
              if (value.isEmpty) {
                return tr('pages.setting.models.model.validator_c8b1622a');
              }
              final uid = int.tryParse(value);
              if (uid == null) {
                return tr('pages.setting.models.model.validator_23ab6757');
              }
              if (uid <= 0) {
                return tr('pages.setting.models.model.validator_932c58e2');
              }
              return null;
            },
          );
        },
      );

      if (result != null) {
        final newUids = result
            .map(int.tryParse)
            .where((e) => e != null)
            .cast<int>()
            .toSet();
        await setUids(newUids);
        if (!context.mounted) return;
        setState();
        SmartDialog.showToast(
          tr('pages.setting.models.model.showtoast_1bd91a7d'),
        );
      }
    },
  );
}

SettingsModel getVideoFilterSelectModel({
  required String title,
  String? subtitle,
  String? suffix,
  required PreferenceKey<int> key,
  required List<int> values,
  int defaultValue = 0,
  bool isFilter = true,
  String? filterScope,
  ValueChanged<int>? onChanged,
  ValueGetter<int>? getValue,
  Future<void> Function(int)? saveValue,
  String Function(int)? valueLabelBuilder,
  String Function(int)? subtitleBuilder,
  String? Function(int)? customValueValidator,
}) {
  assert(
    (getValue == null) == (saveValue == null),
    'getValue 和 saveValue 必须成对提供',
  );
  final persistValue =
      saveValue ??
      (int value) => prefs.write(switch (key) {
        IntKey k => k.to(value),
        StoredKey<int> k => k.to(value),
      });
  int value =
      getValue?.call() ??
      switch (key) {
        IntKey k => prefs.read(k),
        StoredKey<int> k => prefs.stored(k) ?? defaultValue,
      };
  return NormalModel(
    title:
        '$title${isFilter ? tr('pages.setting.models.model.title_9cb5e2a9') : ''}',
    leading: const Icon(Icons.timelapse_outlined),
    subtitle: subtitle,
    getSubtitle: subtitle == null
        ? () {
            if (subtitleBuilder != null) return subtitleBuilder(value);
            if (isFilter) {
              final subtitle = tr(
                'pages.setting.models.model.subtitle_84a80c7a',
                [title, value, suffix ?? ""],
              );
              if (filterScope != null) {
                return tr('pages.setting.models.model.getsubtitle_9518097a', [
                  filterScope,
                  subtitle,
                ]);
              }
              return subtitle;
            }
            return tr('pages.setting.models.model.getsubtitle_9e50d95c', [
              title,
              value,
              suffix ?? "",
            ]);
          }
        : null,
    onTap: (context, setState) async {
      var result = await showAppDialog<int>(
        context: context,
        builder: (context) => SelectDialog<int>(
          title: tr('pages.setting.models.model.title_5bb1546d', [
            title,
            isFilter ? tr('pages.setting.models.model.argument_f8e704cf') : '',
          ]),
          value: value,
          values:
              ([...values, if (!values.contains(value)) value]..sort())
                  .map(
                    (e) => (
                      e,
                      valueLabelBuilder?.call(e) ??
                          (suffix == null ? e.toString() : '$e $suffix'),
                    ),
                  )
                  .toList()
                ..add((-1, tr('settings.customValue'))),
        ),
      );
      if (result != null) {
        if (result == -1 && context.mounted) {
          String valueStr = '';
          await showAppDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(
                tr('pages.setting.models.model.text_59cc4d07', [title]),
              ),
              content: TextField(
                autofocus: true,
                onChanged: (value) => valueStr = value,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(suffixText: suffix),
              ),
              actions: [
                TextButton(
                  onPressed: () => finishRoute(context),
                  child: Text(
                    tr('pages.setting.models.model.text_2cd0f3be'),
                    style: TextStyle(color: ColorScheme.of(context).outline),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    try {
                      final parsed = int.tryParse(valueStr);
                      if (parsed == null) {
                        SmartDialog.showToast(
                          tr('pages.setting.models.model.showtoast_bed614ba'),
                        );
                        return;
                      }
                      final error = customValueValidator?.call(parsed);
                      if (error != null) {
                        SmartDialog.showToast(error);
                        return;
                      }
                      result = parsed;
                      finishRoute(context);
                    } catch (e) {
                      SmartDialog.showToast(e.toString());
                    }
                  },
                  child: Text(tr('pages.setting.models.model.text_fac2a67a')),
                ),
              ],
            ),
          );
        }
        final selected = result;
        if (selected != null && selected != -1) {
          try {
            await persistValue(selected);
          } catch (e) {
            SmartDialog.showToast(
              tr('pages.setting.models.model.showtoast_c1f9e9fc', [e]),
            );
            return;
          }
          value = selected;
          onChanged?.call(value);
          if (context.mounted) setState();
        }
      }
    },
  );
}

SettingsModel sliderSetting({
  required String title,
  required PreferenceKey<num> key,
  required num Function() read,
  required double min,
  required double max,
  void Function(num)? onSaved,
}) {
  return NormalModel(
    id: key.address,
    title: title,
    leading: const Icon(Icons.tune),
    getSubtitle: () => read().toString(),
    onTap: (context, setState) async {
      final current = read();
      final isInt = key is IntKey || key is StoredKey<int>;
      final digits = switch (key) {
        DoubleKey k => k.precision ?? 2,
        _ => isInt ? 0 : 1,
      };
      final result = await showAppDialog<double>(
        context: context,
        builder: (_) => SliderDialog(
          title: Text(title),
          value: current.toDouble().clamp(min, max),
          min: min,
          max: max,
          divisions: key is DoubleKey
              ? key.divisionsFor(min, max)
              : ((max - min) * (isInt ? 1 : 10)).round(),
          precise: digits,
        ),
      );
      if (result == null) return;
      final num value = isInt
          ? result.round()
          : double.parse(result.toStringAsFixed(digits));
      await prefs.write(switch (key) {
        IntKey k => k.to(value.round()),
        DoubleKey k => k.to(value.toDouble()),
        StoredKey<int> k => k.to(value.round()),
        StoredKey<num> k => k.to(value),
      });
      onSaved?.call(value);
      if (context.mounted) setState();
    },
  );
}
