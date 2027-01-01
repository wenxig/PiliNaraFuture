import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/widgets/settings_slider.dart';
import 'package:pilinarafuture/settings/danmaku_merge.dart';
import 'package:pilinarafuture/settings/projection.dart';
import 'package:pilinarafuture/settings/settings.dart';

class DanmakuMergeSettingPage extends StatelessWidget {
  const DanmakuMergeSettingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget hint(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.outline,
        ),
      ),
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr('pages.setting.pages.danmaku_merge_setting.text_7307e73d'),
        ),
        actions: [
          TextButton(
            onPressed: () => saveLocalChange(
              () => prefs.resetAll(DanmakuMergePreferences.keys),
            ),
            child: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_cb5d682b'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          _toggle(
            K.mergeDanmaku,
            tr('pages.setting.pages.danmaku_merge_setting.text_abf66676'),
            tr('pages.setting.pages.danmaku_merge_setting.text_ae696ac7'),
          ),
          _SectionTitle(
            tr(
              'pages.setting.pages.danmaku_merge_setting.sectiontitle_692873dd',
            ),
            theme,
          ),
          _range(
            K.mergeDanmakuWindowSeconds,
            tr('pages.setting.pages.danmaku_merge_setting.text_80f9f984'),
            (n) => tr(
              'pages.setting.pages.danmaku_merge_setting.text_eb4e13c1',
              [n],
            ),
            label: (n) => tr(
              'pages.setting.pages.danmaku_merge_setting.text_c4c041f8',
              [n],
            ),
          ),
          hint(tr('pages.setting.pages.danmaku_merge_setting.text_bfa35256')),
          _SectionTitle(
            tr(
              'pages.setting.pages.danmaku_merge_setting.sectiontitle_022cae70',
            ),
            theme,
          ),
          _toggle(
            K.mergeDanmakuCrossMode,
            tr('pages.setting.pages.danmaku_merge_setting.text_54a50978'),
            tr('pages.setting.pages.danmaku_merge_setting.text_81d41456'),
          ),
          _toggle(
            K.mergeDanmakuSkipSubtitle,
            tr('pages.setting.pages.danmaku_merge_setting.text_0526e280'),
          ),
          _toggle(
            K.mergeDanmakuSkipAdvanced,
            tr('pages.setting.pages.danmaku_merge_setting.text_3e8dce14'),
          ),
          _toggle(
            K.mergeDanmakuSkipBottom,
            tr('pages.setting.pages.danmaku_merge_setting.text_9e66d0cf'),
          ),
          _SectionTitle(
            tr(
              'pages.setting.pages.danmaku_merge_setting.sectiontitle_32e62ed0',
            ),
            theme,
          ),
          _position(),
          _range(
            K.mergeDanmakuMarkThreshold,
            tr('pages.setting.pages.danmaku_merge_setting.text_909cf1b7'),
            (n) => tr(
              'pages.setting.pages.danmaku_merge_setting.text_21528674',
              [n],
            ),
            label: (n) => '> $n',
          ),
          _toggle(
            K.danmakuEnlarge,
            tr('pages.setting.pages.danmaku_merge_setting.text_030e763a'),
            tr('pages.setting.pages.danmaku_merge_setting.text_934bc21a'),
          ),
          SettingsProjection<bool>.field(
            K.danmakuEnlarge,
            builder: (_, enabled) => ListMorph(
              open: enabled,
              child: Column(
                children: [
                  _range(
                    K.danmakuEnlargeThreshold,
                    tr(
                      'pages.setting.pages.danmaku_merge_setting.text_4b908b97',
                    ),
                    (n) => tr(
                      'pages.setting.pages.danmaku_merge_setting.text_b2781cfe',
                      [n],
                    ),
                  ),
                  _range(
                    K.danmakuEnlargeLogBase,
                    tr(
                      'pages.setting.pages.danmaku_merge_setting.text_38ca8692',
                    ),
                    (n) => tr(
                      'pages.setting.pages.danmaku_merge_setting.text_728da5ea',
                      [n],
                    ),
                  ),
                ],
              ),
            ),
          ),
          _SectionTitle(
            tr(
              'pages.setting.pages.danmaku_merge_setting.sectiontitle_91a61fdd',
            ),
            theme,
          ),
          _preset(
            K.mergeDanmakuMaxDistance,
            tr('pages.setting.pages.danmaku_merge_setting.text_58c4508a'),
            (value) => value == 0
                ? tr('pages.setting.pages.danmaku_merge_setting.text_4aefd4a3')
                : tr('pages.setting.pages.danmaku_merge_setting.text_1e68f896'),
            {
              0: tr('pages.setting.pages.danmaku_merge_setting.label_7df5c456'),
              3: tr('pages.setting.pages.danmaku_merge_setting.label_6d8aa1af'),
              5: tr('pages.setting.pages.danmaku_merge_setting.label_ce35d1f9'),
              8: tr('pages.setting.pages.danmaku_merge_setting.label_509feb1a'),
            },
          ),
          hint(tr('pages.setting.pages.danmaku_merge_setting.text_febf81c0')),
          _preset(
            K.mergeDanmakuMaxCosine,
            tr('pages.setting.pages.danmaku_merge_setting.text_556de273'),
            (value) => value > 100
                ? tr('pages.setting.pages.danmaku_merge_setting.text_287dcedd')
                : tr('pages.setting.pages.danmaku_merge_setting.text_244197bc'),
            {
              101: tr(
                'pages.setting.pages.danmaku_merge_setting.label_7df5c456',
              ),
              60: tr(
                'pages.setting.pages.danmaku_merge_setting.label_d7e49bc0',
              ),
              45: tr(
                'pages.setting.pages.danmaku_merge_setting.label_cf6836f9',
              ),
              30: tr(
                'pages.setting.pages.danmaku_merge_setting.label_106e59ff',
              ),
            },
            unit: '%',
          ),
          hint(tr('pages.setting.pages.danmaku_merge_setting.text_72679181')),
          _range(
            K.mergeDanmakuRepresentativePercent,
            tr('pages.setting.pages.danmaku_merge_setting.text_af09c5d4'),
            (n) => tr(
              'pages.setting.pages.danmaku_merge_setting.text_720d60ed',
              [n],
            ),
            label: (n) => '$n%',
            step: 5,
          ),
          _toggle(
            K.mergeDanmakuUsePinyin,
            tr('pages.setting.pages.danmaku_merge_setting.text_04da5435'),
            tr('pages.setting.pages.danmaku_merge_setting.text_99699472'),
          ),
        ],
      ),
    );
  }

  Widget _toggle(BoolKey field, String title, [String? subtitle]) =>
      SettingsProjection<bool>.field(
        field,
        key: ValueKey(field.address),
        builder: (_, value) => SwitchListTile(
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          value: value,
          onChanged: (next) =>
              saveLocalChange(() => prefs.write(field.to(next))),
        ),
      );

  Widget _range(
    IntKey field,
    String title,
    String Function(int) detail, {
    String Function(int)? label,
    int step = 1,
  }) {
    final low = field.min!.toDouble(), high = field.max!.toDouble();
    String format(double raw) {
      final n = raw.round();
      return label?.call(n) ?? '$n';
    }

    return SettingsProjection<int>.field(
      field,
      key: ValueKey(field.address),
      builder: (_, value) => SettingsSlider(
        min: low,
        max: high,
        divisions: (high - low) ~/ step,
        value: value.toDouble(),
        formatValue: format,
        semanticLabel: title,
        onCommit: (v) =>
            saveLocalChange(() => prefs.write(field.to(v.round()))),
        layout: (context, draft, slider) => Column(
          children: [
            ListTile(
              title: Text(title),
              subtitle: Text(detail(draft.round())),
              trailing: Text(
                format(draft),
                style: TextStyle(
                  color: Theme.of(context).colorScheme.primary,
                  fontSize: 16,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: slider,
            ),
          ],
        ),
      ),
    );
  }

  Widget _position() => _choice(
    K.mergeDanmakuMarkPosition,
    tr('pages.setting.pages.danmaku_merge_setting.text_80efb954'),
    (value) => switch (value) {
      0 => tr('pages.setting.pages.danmaku_merge_setting.text_35fecdc5'),
      2 => tr('pages.setting.pages.danmaku_merge_setting.text_09af6bf9'),
      _ => tr('pages.setting.pages.danmaku_merge_setting.text_452efa3e'),
    },
    (value, commit, compact) {
      final choice = SegmentedButton<int>(
        segments: [
          ButtonSegment(
            value: 0,
            label: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_145219e7'),
            ),
          ),
          ButtonSegment(
            value: 1,
            label: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_7371cd29'),
            ),
          ),
          ButtonSegment(
            value: 2,
            label: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_88d9071f'),
            ),
          ),
        ],
        selected: {value},
        onSelectionChanged: (values) => commit(values.single),
      );
      return compact
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: choice,
            )
          : choice;
    },
    minimumWidth: 480,
  );

  Widget _preset(
    IntKey field,
    String title,
    String Function(int) detail,
    Map<int, String> choices, {
    String unit = '',
  }) => _choice(
    field,
    title,
    detail,
    (value, commit, compact) => DropdownButtonHideUnderline(
      child: MorphDropdown<int>(
        value: value,
        isExpanded: compact,
        items: [
          // A legacy custom threshold remains visible and effective.
          if (!choices.containsKey(value))
            DropdownMenuItem(value: value, child: Text('$value$unit')),
          for (final item in choices.entries)
            DropdownMenuItem(value: item.key, child: Text(item.value)),
        ],
        onChanged: (selection) {
          if (selection != null) commit(selection);
        },
      ),
    ),
  );

  Widget _choice(
    IntKey field,
    String title,
    String Function(int) detail,
    Widget Function(int value, ValueChanged<int> commit, bool compact) build, {
    double minimumWidth = 340,
  }) => SettingsProjection<int>.field(
    field,
    key: ValueKey(field.address),
    builder: (context, value) => LayoutBuilder(
      builder: (context, bounds) {
        final compact =
            bounds.maxWidth <
            MediaQuery.textScalerOf(context).scale(16) / 16 * minimumWidth;
        final control = build(
          value,
          (v) => saveLocalChange(() => prefs.write(field.to(v))),
          compact,
        );
        final tile = ListTile(
          title: Text(title),
          subtitle: Text(detail(value)),
          trailing: compact ? null : control,
        );
        if (!compact) return tile;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            tile,
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: control,
            ),
          ],
        );
      },
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, this.theme);

  final String text;
  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
