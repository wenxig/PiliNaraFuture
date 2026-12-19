import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/pages/audio/controller.dart'
    show AudioController;
import 'package:pilinarafuture/pages/setting/widgets/select_dialog.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

class LoudnessSettingPage extends StatefulWidget {
  const LoudnessSettingPage({super.key});

  @override
  State<LoudnessSettingPage> createState() => _LoudnessSettingPageState();
}

class _LoudnessSettingPageState extends State<LoudnessSettingPage> {
  late String _mode;
  late String _lastEnabledMode;
  late String _fallbackMode;
  late double _targetLufs;
  late double _strength;
  late bool _showPlayerBtn;

  @override
  void initState() {
    super.initState();
    _reloadFromPref();
  }

  void _reloadFromPref() {
    _mode = Pref.audioNormalization;
    _lastEnabledMode = Pref.lastEnabledAudioNormalization;
    _fallbackMode = Pref.fallbackNormalization;
    _targetLufs = Pref.loudnessTarget.toDouble();
    _strength = Pref.loudnessStrength.toDouble();
    _showPlayerBtn = Pref.showPlayerLoudnessBtn;
  }

  bool get _isEnabled => AudioNormalization.isEnabledConfig(_mode);

  String get _activeOrLastMode => _isEnabled ? _mode : _lastEnabledMode;

  bool get _usesLoudnorm =>
      _activeOrLastMode == AudioNormalization.loudnormCode ||
      AudioNormalization.loudnormRegExp.hasMatch(_activeOrLastMode);

  void _syncPlayers() {
    PlPlayerController.instance?.syncAudioNormalizationFromPref();
    AudioController.syncAllAudioNormalization();
  }

  void _toggleEnabled(bool enabled) {
    setState(() {
      if (enabled) {
        _mode = AudioNormalization.isEnabledConfig(_lastEnabledMode)
            ? _lastEnabledMode
            : AudioNormalization.bewlyCode;
        _lastEnabledMode = _mode;
      } else {
        if (_isEnabled) {
          _lastEnabledMode = _mode;
        }
        _mode = AudioNormalization.disableCode;
      }
    });
    GStorage.setting.put(SettingBoxKey.audioNormalization, _mode);
    GStorage.setting.put(
      SettingBoxKey.lastEnabledAudioNormalization,
      _lastEnabledMode,
    );
    _syncPlayers();
  }

  Future<void> _selectMode({bool isFallback = false}) async {
    final current = isFallback ? _fallbackMode : _activeOrLastMode;
    final options = <(String, String)>[
      if (isFallback)
        (AudioNormalization.disableCode, AudioNormalization.disable.title),
      (AudioNormalization.bewlyCode, '${AudioNormalization.bewly.title}（推荐）'),
      (AudioNormalization.dynaudnormCode, AudioNormalization.dynaudnorm.title),
      if (!isFallback)
        (AudioNormalization.loudnormCode, AudioNormalization.loudnorm.title),
      if (current != AudioNormalization.disableCode &&
          current != AudioNormalization.bewlyCode &&
          current != AudioNormalization.dynaudnormCode &&
          current != AudioNormalization.loudnormCode &&
          current != AudioNormalization.customCode)
        (current, '自定义: $current'),
      (AudioNormalization.customCode, AudioNormalization.custom.title),
    ];

    final res = await showDialog<String>(
      context: context,
      builder: (context) => SelectDialog<String>(
        title: isFallback
            ? tr('pages.setting.pages.loudness_setting.title_3ebfefe9')
            : tr('pages.setting.pages.loudness_setting.title_af94a914'),
        toggleable: false,
        value: current,
        values: options,
      ),
    );

    if (res == null || !mounted) return;

    if (res == AudioNormalization.customCode) {
      final initialCustom =
          (current != AudioNormalization.disableCode &&
              current != AudioNormalization.bewlyCode &&
              current != AudioNormalization.dynaudnormCode &&
              current != AudioNormalization.loudnormCode &&
              current != AudioNormalization.customCode)
          ? current
          : '';
      final customParam = await _promptCustomParam(initialValue: initialCustom);
      if (customParam == null || !mounted) return;
      final trimmed = customParam.trim();
      if (trimmed.isEmpty) return;
      _applySelectedMode(trimmed, isFallback: isFallback);
    } else {
      _applySelectedMode(res, isFallback: isFallback);
    }
  }

  void _applySelectedMode(String selected, {required bool isFallback}) {
    if (isFallback) {
      setState(() => _fallbackMode = selected);
      GStorage.setting.put(SettingBoxKey.fallbackNormalization, selected);
      _syncPlayers();
      return;
    }

    setState(() {
      _mode = selected;
      if (AudioNormalization.isEnabledConfig(selected)) {
        _lastEnabledMode = selected;
      }
    });
    GStorage.setting.put(SettingBoxKey.audioNormalization, _mode);
    if (AudioNormalization.isEnabledConfig(selected)) {
      GStorage.setting.put(
        SettingBoxKey.lastEnabledAudioNormalization,
        _lastEnabledMode,
      );
    }
    _syncPlayers();
  }

  Future<String?> _promptCustomParam({String initialValue = ''}) {
    final textController = TextEditingController(text: initialValue);
    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.setting.pages.loudness_setting.text_416093be')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(tr('pages.setting.pages.loudness_setting.text_b1bcc57a')),
            TextField(
              controller: textController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: tr(
                  'pages.setting.pages.loudness_setting.hinttext_fbe66f95',
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: Get.back,
            child: Text(
              tr('pages.setting.pages.loudness_setting.text_2cd0f3be'),
              style: TextStyle(color: ColorScheme.of(context).outline),
            ),
          ),
          TextButton(
            onPressed: () => Get.back(result: textController.text),
            child: Text(
              tr('pages.setting.pages.loudness_setting.text_fac2a67a'),
            ),
          ),
        ],
      ),
    );
  }

  void _onTargetChanged(double value) {
    final rounded = value.round();
    setState(() {
      _targetLufs = value;
      if (!_isEnabled || _mode != AudioNormalization.bewlyCode) {
        _mode = AudioNormalization.bewlyCode;
        _lastEnabledMode = AudioNormalization.bewlyCode;
      }
    });
    PlPlayerController.instance?.setLoudnessTarget(rounded, persist: false);
  }

  void _onTargetChangeEnd(double value) {
    final rounded = value.round();
    GStorage.setting.put(SettingBoxKey.audioNormalization, _mode);
    GStorage.setting.put(
      SettingBoxKey.lastEnabledAudioNormalization,
      _lastEnabledMode,
    );
    GStorage.setting.put(SettingBoxKey.loudnessTarget, rounded);
    _syncPlayers();
  }

  void _onStrengthChanged(double value) {
    final rounded = value.round();
    setState(() {
      _strength = value;
      if (!_isEnabled || _mode != AudioNormalization.bewlyCode) {
        _mode = AudioNormalization.bewlyCode;
        _lastEnabledMode = AudioNormalization.bewlyCode;
      }
    });
    PlPlayerController.instance?.setLoudnessStrength(rounded, persist: false);
  }

  void _onStrengthChangeEnd(double value) {
    final rounded = value.round();
    GStorage.setting.put(SettingBoxKey.audioNormalization, _mode);
    GStorage.setting.put(
      SettingBoxKey.lastEnabledAudioNormalization,
      _lastEnabledMode,
    );
    GStorage.setting.put(SettingBoxKey.loudnessStrength, rounded);
    _syncPlayers();
  }

  void _onShowBtnChanged(bool value) {
    setState(() => _showPlayerBtn = value);
    GStorage.setting.put(SettingBoxKey.showPlayerLoudnessBtn, value);
    PlPlayerController.instance?.setShowPlayerLoudnessBtn(value);
  }

  void _reset() {
    final keys = <String>[
      SettingBoxKey.audioNormalization,
      SettingBoxKey.lastEnabledAudioNormalization,
      SettingBoxKey.fallbackNormalization,
      SettingBoxKey.loudnessTarget,
      SettingBoxKey.loudnessStrength,
      SettingBoxKey.showPlayerLoudnessBtn,
    ];
    for (final key in keys) {
      GStorage.setting.delete(key);
    }
    setState(_reloadFromPref);
    _syncPlayers();
  }

  String _modeSubtitle(String mode) => switch (mode) {
    AudioNormalization.bewlyCode => tr(
      'pages.setting.pages.loudness_setting.modesubtitle_471996d6',
    ),
    AudioNormalization.dynaudnormCode => tr(
      'pages.setting.pages.loudness_setting.modesubtitle_257179a7',
    ),
    AudioNormalization.loudnormCode => tr(
      'pages.setting.pages.loudness_setting.modesubtitle_d191c735',
    ),
    _ => tr('pages.setting.pages.loudness_setting.modesubtitle_42ec9464', [
      mode,
    ]),
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isBewly = _activeOrLastMode == AudioNormalization.bewlyCode;
    final activePlayer = PlPlayerController.instance;
    final hasActiveVideo = activePlayer?.videoPlayerController != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('pages.setting.pages.loudness_setting.text_5431dc7b')),
        actions: [
          TextButton(
            onPressed: _reset,
            child: Text(
              tr('pages.setting.pages.loudness_setting.text_cb5d682b'),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          SwitchListTile(
            title: Text(
              tr('pages.setting.pages.loudness_setting.text_8f7179f4'),
            ),
            subtitle: Text(
              tr('pages.setting.pages.loudness_setting.text_53c6994b'),
            ),
            value: _isEnabled,
            onChanged: _toggleEnabled,
          ),
          _SectionTitle(
            tr('pages.setting.pages.loudness_setting.sectiontitle_692873dd'),
            theme,
          ),
          ListTile(
            title: Text(
              tr('pages.setting.pages.loudness_setting.text_af94a914'),
            ),
            subtitle: Text(_modeSubtitle(_activeOrLastMode)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 140),
                  child: Text(
                    AudioNormalization.getTitleFromConfig(_activeOrLastMode),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: 14,
                    ),
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: theme.colorScheme.outline,
                ),
              ],
            ),
            onTap: _selectMode,
          ),
          if (_usesLoudnorm)
            ListTile(
              title: Text(
                tr('pages.setting.pages.loudness_setting.text_bffd9b6d'),
              ),
              subtitle: Text(
                tr('pages.setting.pages.loudness_setting.text_b244f804'),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    AudioNormalization.getTitleFromConfig(_fallbackMode),
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: 14,
                    ),
                  ),
                  Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: theme.colorScheme.outline,
                  ),
                ],
              ),
              onTap: () => _selectMode(isFallback: true),
            ),
          if (isBewly) ...[
            ListTile(
              title: Text(
                tr('pages.setting.pages.loudness_setting.text_8af0e5d3'),
              ),
              subtitle: Text(
                tr('pages.setting.pages.loudness_setting.text_6b738380', [
                  _targetLufs.round(),
                ]),
              ),
              trailing: Text(
                tr('pages.setting.pages.loudness_setting.text_5785ff87', [
                  _targetLufs.round(),
                ]),
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontSize: 16,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Slider(
                value: _targetLufs,
                min: AudioNormalization.minTargetLufs.toDouble(),
                max: AudioNormalization.maxTargetLufs.toDouble(),
                divisions:
                    AudioNormalization.maxTargetLufs -
                    AudioNormalization.minTargetLufs,
                label: '${_targetLufs.round()} LUFS',
                onChanged: _onTargetChanged,
                onChangeEnd: _onTargetChangeEnd,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                tr('pages.setting.pages.loudness_setting.text_173fdbdf'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
            ListTile(
              title: Text(
                tr('pages.setting.pages.loudness_setting.text_69b1d596'),
              ),
              subtitle: Text(
                tr('pages.setting.pages.loudness_setting.text_47be9f02', [
                  _strength.round(),
                ]),
              ),
              trailing: Text(
                '${_strength.round()}%',
                style: TextStyle(
                  color: theme.colorScheme.primary,
                  fontSize: 16,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Slider(
                value: _strength,
                min: AudioNormalization.minStrength.toDouble(),
                max: AudioNormalization.maxStrength.toDouble(),
                divisions: 20,
                label: '${_strength.round()}%',
                onChanged: _onStrengthChanged,
                onChangeEnd: _onStrengthChangeEnd,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                tr('pages.setting.pages.loudness_setting.text_dca592e6'),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.outline,
                ),
              ),
            ),
          ],
          _SectionTitle(
            tr('pages.setting.pages.loudness_setting.sectiontitle_88b9b73f'),
            theme,
          ),
          SwitchListTile(
            title: Text(
              tr('pages.setting.pages.loudness_setting.text_d349a376'),
            ),
            subtitle: Text(
              tr('pages.setting.pages.loudness_setting.text_dcf2d356'),
            ),
            value: _showPlayerBtn,
            onChanged: _onShowBtnChanged,
          ),
          if (hasActiveVideo)
            Obx(() {
              final summary = activePlayer!.loudnessActiveSummary;
              return ListTile(
                title: Text(
                  tr('pages.setting.pages.loudness_setting.text_f453a8fa'),
                ),
                subtitle: Text(summary.shortStatusText),
                leading: Icon(
                  Icons.graphic_eq,
                  color: summary.enabled
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline,
                ),
              );
            }),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              tr('pages.setting.pages.loudness_setting.text_4822309b'),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.outline,
              ),
            ),
          ),
        ],
      ),
    );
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
