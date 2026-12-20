import 'package:pilinarafuture/pages/setting/widgets/settings_slider.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:material_ui/material_ui.dart';

class DanmakuMergeSettingPage extends StatefulWidget {
  const DanmakuMergeSettingPage({super.key});

  @override
  State<DanmakuMergeSettingPage> createState() =>
      _DanmakuMergeSettingPageState();
}

class _DanmakuMergeSettingPageState extends State<DanmakuMergeSettingPage> {
  static final List<_MergePreset> _distancePresets = <_MergePreset>[
    _MergePreset(
      value: 0,
      label: tr('pages.setting.pages.danmaku_merge_setting.label_7df5c456'),
    ),
    _MergePreset(
      value: 3,
      label: tr('pages.setting.pages.danmaku_merge_setting.label_6d8aa1af'),
    ),
    _MergePreset(
      value: 5,
      label: tr('pages.setting.pages.danmaku_merge_setting.label_ce35d1f9'),
    ),
    _MergePreset(
      value: 8,
      label: tr('pages.setting.pages.danmaku_merge_setting.label_509feb1a'),
    ),
  ];

  static final List<_MergePreset> _cosinePresets = <_MergePreset>[
    _MergePreset(
      value: 101,
      label: tr('pages.setting.pages.danmaku_merge_setting.label_7df5c456'),
    ),
    _MergePreset(
      value: 60,
      label: tr('pages.setting.pages.danmaku_merge_setting.label_d7e49bc0'),
    ),
    _MergePreset(
      value: 45,
      label: tr('pages.setting.pages.danmaku_merge_setting.label_cf6836f9'),
    ),
    _MergePreset(
      value: 30,
      label: tr('pages.setting.pages.danmaku_merge_setting.label_106e59ff'),
    ),
  ];

  late bool _mergeDanmaku;
  late double _windowSeconds;
  late int _maxDistance;
  late int _maxCosine;
  late double _representativePercent;
  late bool _usePinyin;
  late bool _crossMode;
  late bool _skipSubtitle;
  late bool _skipAdvanced;
  late bool _skipBottom;
  late int _markPosition;
  late double _markThreshold;
  late bool _enlarge;
  late double _enlargeThreshold;
  late double _enlargeLogBase;

  @override
  void initState() {
    super.initState();
    _mergeDanmaku = Pref.mergeDanmaku;
    _windowSeconds = Pref.mergeDanmakuWindowSeconds.toDouble();
    _maxDistance = _normalizePresetValue(
      Pref.mergeDanmakuMaxDistance,
      _distancePresets,
    );
    _maxCosine = _normalizePresetValue(
      Pref.mergeDanmakuMaxCosine,
      _cosinePresets,
    );
    _representativePercent = Pref.mergeDanmakuRepresentativePercent.toDouble();
    _usePinyin = Pref.mergeDanmakuUsePinyin;
    _crossMode = Pref.mergeDanmakuCrossMode;
    _skipSubtitle = Pref.mergeDanmakuSkipSubtitle;
    _skipAdvanced = Pref.mergeDanmakuSkipAdvanced;
    _skipBottom = Pref.mergeDanmakuSkipBottom;
    _markPosition = Pref.mergeDanmakuMarkPosition;
    _markThreshold = Pref.mergeDanmakuMarkThreshold.toDouble();
    _enlarge = Pref.danmakuEnlarge;
    _enlargeThreshold = Pref.danmakuEnlargeThreshold.toDouble();
    _enlargeLogBase = Pref.danmakuEnlargeLogBase.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          tr('pages.setting.pages.danmaku_merge_setting.text_7307e73d'),
        ),
        actions: [
          TextButton(
            onPressed: _reset,
            child: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_cb5d682b'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          SwitchListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_abf66676'),
            ),
            subtitle: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_ae696ac7'),
            ),
            value: _mergeDanmaku,
            onChanged: (value) => _updateBool(
              () => _mergeDanmaku = value,
              SettingBoxKey.mergeDanmaku,
              value,
            ),
          ),
          _SectionTitle(
            tr(
              'pages.setting.pages.danmaku_merge_setting.sectiontitle_692873dd',
            ),
            theme,
          ),
          ListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_80f9f984'),
            ),
            subtitle: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_eb4e13c1', [
                _windowSeconds.round(),
              ]),
            ),
            trailing: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_c4c041f8', [
                _windowSeconds.round(),
              ]),
              style: TextStyle(color: theme.colorScheme.primary, fontSize: 16),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SettingsSlider(
              value: _windowSeconds,
              min: 5,
              max: 40,
              divisions: 35,
              label: '${_windowSeconds.round()}',
              onPreview: (value) => _updateDouble(() => _windowSeconds = value),
              onCommit: (value) => _persist(
                SettingBoxKey.mergeDanmakuWindowSeconds,
                value.round(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_bfa35256'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ),
          _SectionTitle(
            tr(
              'pages.setting.pages.danmaku_merge_setting.sectiontitle_022cae70',
            ),
            theme,
          ),
          SwitchListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_54a50978'),
            ),
            subtitle: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_81d41456'),
            ),
            value: _crossMode,
            onChanged: (value) => _updateBool(
              () => _crossMode = value,
              SettingBoxKey.mergeDanmakuCrossMode,
              value,
            ),
          ),
          SwitchListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_0526e280'),
            ),
            value: _skipSubtitle,
            onChanged: (value) => _updateBool(
              () => _skipSubtitle = value,
              SettingBoxKey.mergeDanmakuSkipSubtitle,
              value,
            ),
          ),
          SwitchListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_3e8dce14'),
            ),
            value: _skipAdvanced,
            onChanged: (value) => _updateBool(
              () => _skipAdvanced = value,
              SettingBoxKey.mergeDanmakuSkipAdvanced,
              value,
            ),
          ),
          SwitchListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_9e66d0cf'),
            ),
            value: _skipBottom,
            onChanged: (value) => _updateBool(
              () => _skipBottom = value,
              SettingBoxKey.mergeDanmakuSkipBottom,
              value,
            ),
          ),
          _SectionTitle(
            tr(
              'pages.setting.pages.danmaku_merge_setting.sectiontitle_32e62ed0',
            ),
            theme,
          ),
          ListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_80efb954'),
            ),
            subtitle: Text(switch (_markPosition) {
              0 => tr(
                'pages.setting.pages.danmaku_merge_setting.text_35fecdc5',
              ),
              2 => tr(
                'pages.setting.pages.danmaku_merge_setting.text_09af6bf9',
              ),
              _ => tr(
                'pages.setting.pages.danmaku_merge_setting.text_452efa3e',
              ),
            }),
            trailing: SegmentedButton<int>(
              segments: [
                ButtonSegment<int>(
                  value: 0,
                  label: Text(
                    tr(
                      'pages.setting.pages.danmaku_merge_setting.text_145219e7',
                    ),
                  ),
                ),
                ButtonSegment<int>(
                  value: 1,
                  label: Text(
                    tr(
                      'pages.setting.pages.danmaku_merge_setting.text_7371cd29',
                    ),
                  ),
                ),
                ButtonSegment<int>(
                  value: 2,
                  label: Text(
                    tr(
                      'pages.setting.pages.danmaku_merge_setting.text_88d9071f',
                    ),
                  ),
                ),
              ],
              selected: {_markPosition},
              onSelectionChanged: (selection) {
                final value = selection.first;
                _updateInt(
                  () => _markPosition = value,
                  SettingBoxKey.mergeDanmakuMarkPosition,
                  value,
                );
              },
            ),
          ),
          ListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_909cf1b7'),
            ),
            subtitle: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_21528674', [
                _markThreshold.round(),
              ]),
            ),
            trailing: Text(
              '> ${_markThreshold.round()}',
              style: TextStyle(color: theme.colorScheme.primary, fontSize: 16),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SettingsSlider(
              value: _markThreshold,
              min: 1,
              max: 20,
              divisions: 19,
              label: '${_markThreshold.round()}',
              onPreview: (value) => _updateDouble(() => _markThreshold = value),
              onCommit: (value) => _persist(
                SettingBoxKey.mergeDanmakuMarkThreshold,
                value.round(),
              ),
            ),
          ),
          SwitchListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_030e763a'),
            ),
            subtitle: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_934bc21a'),
            ),
            value: _enlarge,
            onChanged: (value) => _updateBool(
              () => _enlarge = value,
              SettingBoxKey.danmakuEnlarge,
              value,
            ),
          ),
          if (_enlarge) ...[
            ListTile(
              title: Text(
                tr('pages.setting.pages.danmaku_merge_setting.text_4b908b97'),
              ),
              subtitle: Text(
                tr('pages.setting.pages.danmaku_merge_setting.text_b2781cfe', [
                  _enlargeThreshold.round(),
                ]),
              ),
              trailing: Text(
                '${_enlargeThreshold.round()}',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontSize: 16,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SettingsSlider(
                value: _enlargeThreshold,
                min: 2,
                max: 20,
                divisions: 18,
                label: '${_enlargeThreshold.round()}',
                onPreview: (value) =>
                    _updateDouble(() => _enlargeThreshold = value),
                onCommit: (value) => _persist(
                  SettingBoxKey.danmakuEnlargeThreshold,
                  value.round(),
                ),
              ),
            ),
            ListTile(
              title: Text(
                tr('pages.setting.pages.danmaku_merge_setting.text_38ca8692'),
              ),
              subtitle: Text(
                tr('pages.setting.pages.danmaku_merge_setting.text_728da5ea', [
                  _enlargeLogBase.round(),
                ]),
              ),
              trailing: Text(
                '${_enlargeLogBase.round()}',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontSize: 16,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SettingsSlider(
                value: _enlargeLogBase,
                min: 3,
                max: 10,
                divisions: 7,
                label: '${_enlargeLogBase.round()}',
                onPreview: (value) =>
                    _updateDouble(() => _enlargeLogBase = value),
                onCommit: (value) => _persist(
                  SettingBoxKey.danmakuEnlargeLogBase,
                  value.round(),
                ),
              ),
            ),
          ],
          _SectionTitle(
            tr(
              'pages.setting.pages.danmaku_merge_setting.sectiontitle_91a61fdd',
            ),
            theme,
          ),
          ListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_58c4508a'),
            ),
            subtitle: Text(
              _maxDistance == 0
                  ? tr(
                      'pages.setting.pages.danmaku_merge_setting.text_4aefd4a3',
                    )
                  : tr(
                      'pages.setting.pages.danmaku_merge_setting.text_1e68f896',
                    ),
            ),
            trailing: _PresetDropdown(
              value: _maxDistance,
              presets: _distancePresets,
              onChanged: (value) => _updateInt(
                () => _maxDistance = value,
                SettingBoxKey.mergeDanmakuMaxDistance,
                value,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_febf81c0'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ),
          ListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_556de273'),
            ),
            subtitle: Text(
              _maxCosine > 100
                  ? tr(
                      'pages.setting.pages.danmaku_merge_setting.text_287dcedd',
                    )
                  : tr(
                      'pages.setting.pages.danmaku_merge_setting.text_244197bc',
                    ),
            ),
            trailing: _PresetDropdown(
              value: _maxCosine,
              presets: _cosinePresets,
              onChanged: (value) => _updateInt(
                () => _maxCosine = value,
                SettingBoxKey.mergeDanmakuMaxCosine,
                value,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_72679181'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ),
          ListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_af09c5d4'),
            ),
            subtitle: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_720d60ed', [
                _representativePercent.round(),
              ]),
            ),
            trailing: Text(
              '${_representativePercent.round()}%',
              style: TextStyle(color: theme.colorScheme.primary, fontSize: 16),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SettingsSlider(
              value: _representativePercent,
              min: 0,
              max: 100,
              divisions: 20,
              label: '${_representativePercent.round()}',
              onPreview: (value) =>
                  _updateDouble(() => _representativePercent = value),
              onCommit: (value) => _persist(
                SettingBoxKey.mergeDanmakuRepresentativePercent,
                value.round(),
              ),
            ),
          ),
          SwitchListTile(
            title: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_04da5435'),
            ),
            subtitle: Text(
              tr('pages.setting.pages.danmaku_merge_setting.text_99699472'),
            ),
            value: _usePinyin,
            onChanged: (value) => _updateBool(
              () => _usePinyin = value,
              SettingBoxKey.mergeDanmakuUsePinyin,
              value,
            ),
          ),
        ],
      ),
    );
  }

  void _updateBool(VoidCallback updateState, String key, bool value) {
    setState(updateState);
    _persist(key, value);
  }

  void _updateInt(VoidCallback updateState, String key, int value) {
    setState(updateState);
    _persist(key, value);
  }

  void _updateDouble(VoidCallback updateState) {
    setState(updateState);
  }

  void _persist(String key, dynamic value) {
    GStorage.setting.put(key, value);
  }

  void _reset() {
    final keys = <String>[
      SettingBoxKey.mergeDanmaku,
      SettingBoxKey.mergeDanmakuWindowSeconds,
      SettingBoxKey.mergeDanmakuMaxDistance,
      SettingBoxKey.mergeDanmakuMaxCosine,
      SettingBoxKey.mergeDanmakuRepresentativePercent,
      SettingBoxKey.mergeDanmakuUsePinyin,
      SettingBoxKey.mergeDanmakuCrossMode,
      SettingBoxKey.mergeDanmakuSkipSubtitle,
      SettingBoxKey.mergeDanmakuSkipAdvanced,
      SettingBoxKey.mergeDanmakuSkipBottom,
      SettingBoxKey.mergeDanmakuMarkPosition,
      SettingBoxKey.mergeDanmakuMarkThreshold,
      SettingBoxKey.danmakuEnlarge,
      SettingBoxKey.danmakuEnlargeThreshold,
      SettingBoxKey.danmakuEnlargeLogBase,
    ];
    for (final key in keys) {
      GStorage.setting.delete(key);
    }
    setState(() {
      _mergeDanmaku = Pref.mergeDanmaku;
      _windowSeconds = Pref.mergeDanmakuWindowSeconds.toDouble();
      _maxDistance = _normalizePresetValue(
        Pref.mergeDanmakuMaxDistance,
        _distancePresets,
      );
      _maxCosine = _normalizePresetValue(
        Pref.mergeDanmakuMaxCosine,
        _cosinePresets,
      );
      _representativePercent = Pref.mergeDanmakuRepresentativePercent
          .toDouble();
      _usePinyin = Pref.mergeDanmakuUsePinyin;
      _crossMode = Pref.mergeDanmakuCrossMode;
      _skipSubtitle = Pref.mergeDanmakuSkipSubtitle;
      _skipAdvanced = Pref.mergeDanmakuSkipAdvanced;
      _skipBottom = Pref.mergeDanmakuSkipBottom;
      _markPosition = Pref.mergeDanmakuMarkPosition;
      _markThreshold = Pref.mergeDanmakuMarkThreshold.toDouble();
      _enlarge = Pref.danmakuEnlarge;
      _enlargeThreshold = Pref.danmakuEnlargeThreshold.toDouble();
      _enlargeLogBase = Pref.danmakuEnlargeLogBase.toDouble();
    });
  }

  static int _normalizePresetValue(int value, List<_MergePreset> presets) {
    return presets.any((preset) => preset.value == value)
        ? value
        : presets.first.value;
  }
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

class _PresetDropdown extends StatelessWidget {
  const _PresetDropdown({
    required this.value,
    required this.presets,
    required this.onChanged,
  });

  final int value;
  final List<_MergePreset> presets;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonHideUnderline(
      child: DropdownButton<int>(
        value: value,
        items: presets
            .map(
              (preset) => DropdownMenuItem<int>(
                value: preset.value,
                child: Text(preset.label),
              ),
            )
            .toList(growable: false),
        onChanged: (value) {
          if (value != null) {
            onChanged(value);
          }
        },
      ),
    );
  }
}

class _MergePreset {
  const _MergePreset({required this.value, required this.label});

  final int value;
  final String label;
}
