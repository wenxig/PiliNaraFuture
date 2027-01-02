import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/player/presentation/loudness_slider.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/pages/setting/widgets/select_dialog.dart';
import 'package:pilinarafuture/playback/audio_filters.dart';
import 'package:pilinarafuture/playback/loudness.dart';
import 'package:pilinarafuture/settings/settings.dart';

class LoudnessSettingPage extends StatefulWidget {
  const LoudnessSettingPage({required this.settings, this.active, super.key});
  final Settings settings;
  final AudioFilters? Function()? active;

  @override
  State<LoudnessSettingPage> createState() => _LoudnessSettingPageState();
}

class _LoudnessSettingPageState extends State<LoudnessSettingPage> {
  late final _controls = LoudnessControl(
    widget.settings,
    onFilters: () => widget.active?.call()?.loudness.refresh(),
  );

  @override
  void dispose() {
    _controls.close();
    super.dispose();
  }

  bool _isCustom(String mode) => !const {
    AudioNormalization.disableCode,
    AudioNormalization.bewlyCode,
    AudioNormalization.dynaudnormCode,
    AudioNormalization.loudnormCode,
    AudioNormalization.customCode,
  }.contains(mode);

  Future<void> _selectMode({bool isFallback = false}) async {
    final current = isFallback
        ? _controls.filters.fallback
        : _controls.preferred;
    final options = <(String, String)>[
      if (isFallback)
        (AudioNormalization.disableCode, AudioNormalization.disable.title),
      (AudioNormalization.bewlyCode, '${AudioNormalization.bewly.title}（推荐）'),
      (AudioNormalization.dynaudnormCode, AudioNormalization.dynaudnorm.title),
      if (!isFallback)
        (AudioNormalization.loudnormCode, AudioNormalization.loudnorm.title),
      if (_isCustom(current)) (current, tr('loudness.custom', [current])),
      (AudioNormalization.customCode, AudioNormalization.custom.title),
    ];

    final res = await showAppDialog<String>(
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
      final initialCustom = _isCustom(current) ? current : '';
      final customParam = await _promptCustomParam(initialValue: initialCustom);
      if (customParam == null || !mounted) return;
      final trimmed = customParam.trim();
      if (trimmed.isEmpty) return;
      _controls.select(trimmed, fallback: isFallback);
    } else {
      _controls.select(res, fallback: isFallback);
    }
  }

  Future<String?> _promptCustomParam({String initialValue = ''}) {
    var input = initialValue;
    return showAppDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.setting.pages.loudness_setting.text_416093be')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Text(tr('pages.setting.pages.loudness_setting.text_b1bcc57a')),
            TextFormField(
              initialValue: initialValue,
              onChanged: (value) => input = value,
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
            onPressed: () => dismissRoute(context),
            child: Text(
              tr('pages.setting.pages.loudness_setting.text_2cd0f3be'),
              style: TextStyle(color: ColorScheme.of(context).outline),
            ),
          ),
          TextButton(
            onPressed: () => finishRoute(context, input),
            child: Text(
              tr('pages.setting.pages.loudness_setting.text_fac2a67a'),
            ),
          ),
        ],
      ),
    );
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
  Widget build(BuildContext context) => SignalBuilder(
    builder: (context) {
      final theme = Theme.of(context);
      final current = _controls.preferred;
      final filters = _controls.filters;
      final isBewly = current == AudioNormalization.bewlyCode;
      final activePlayer = widget.active?.call();

      return Scaffold(
        appBar: AppBar(
          title: Text(tr('pages.setting.pages.loudness_setting.text_5431dc7b')),
          actions: [
            TextButton(
              onPressed: () => _controls.reset(includeFallback: true),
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
              value: _controls.enabled,
              onChanged: _controls.toggle,
            ),
            _SectionTitle(
              tr('pages.setting.pages.loudness_setting.sectiontitle_692873dd'),
              theme,
            ),
            ListTile(
              title: Text(
                tr('pages.setting.pages.loudness_setting.text_af94a914'),
              ),
              subtitle: Text(_modeSubtitle(current)),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      AudioNormalization.getTitleFromConfig(current),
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
            ListMorph(
              open: _controls.usesLoudnorm,
              child: ListTile(
                title: Text(
                  tr('pages.setting.pages.loudness_setting.text_bffd9b6d'),
                ),
                subtitle: Text(
                  tr('pages.setting.pages.loudness_setting.text_b244f804'),
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 140),
                      child: Text(
                        AudioNormalization.getTitleFromConfig(filters.fallback),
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
                onTap: () => _selectMode(isFallback: true),
              ),
            ),
            ListMorph(
              open: isBewly,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ListTile(
                    title: Text(
                      tr('pages.setting.pages.loudness_setting.text_8af0e5d3'),
                    ),
                    subtitle: Text(
                      tr('pages.setting.pages.loudness_setting.text_6b738380', [
                        filters.targetLufs,
                      ]),
                    ),
                    trailing: Text(
                      tr('pages.setting.pages.loudness_setting.text_5785ff87', [
                        filters.targetLufs,
                      ]),
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: LoudnessSlider(
                      controls: _controls,
                      parameter: .target,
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
                        filters.strength,
                      ]),
                    ),
                    trailing: Text(
                      '${filters.strength}%',
                      style: TextStyle(
                        color: theme.colorScheme.primary,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: LoudnessSlider(
                      controls: _controls,
                      parameter: .strength,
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
              ),
            ),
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
              value: _controls.showButton,
              onChanged: _controls.show,
            ),
            if (activePlayer != null)
              SignalBuilder(
                builder: (_) {
                  final summary = activePlayer.summary;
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
                },
              ),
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
    },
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
