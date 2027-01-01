import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/horizontal_adjustment.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/reveal.dart';
import 'package:pilinarafuture/features/live/presentation/floating_card.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/live_room/superchat/preview.dart';
import 'package:pilinarafuture/pages/live_room/superchat/superchat_card.dart';
import 'package:pilinarafuture/pages/setting/widgets/settings_slider.dart';
import 'package:pilinarafuture/platform/screen.dart';
import 'package:pilinarafuture/settings/projection.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/super_chat.dart';

class FullScreenSc extends StatefulWidget {
  const FullScreenSc({super.key});

  @override
  State<FullScreenSc> createState() => _FullScreenScState();
}

class _FullScreenScState extends State<FullScreenSc> {
  final _orientation = LandscapePreview();
  late final _sample = previewSuperChat();
  final _draft = ValueNotifier<Map<PreferenceKey<Object>, double>>(const {});

  @override
  void initState() {
    super.initState();
    _orientation.enter();
  }

  @override
  void dispose() {
    _draft.dispose();
    _orientation.close(autoRotate: prefs.read(K.horizontalScreen));
    super.dispose();
  }

  void _preview(PreferenceKey<Object> field, double? value) {
    if (_draft.value[field] == value) return;
    final next = {..._draft.value};
    if (value == null) {
      next.remove(field);
    } else {
      next[field] = value;
    }
    _draft.value = next;
  }

  Future<void> _commit(
    PreferenceKey<Object> field,
    double value,
    Change change,
  ) async {
    await saveLocalChange(() => prefs.write(change));
    if (mounted && _draft.value[field] == value) _preview(field, null);
  }

  Future<void> _reset() async {
    _draft.value = const {};
    await saveLocalChange(() => prefs.resetAll(SuperChatPreferences.keys));
  }

  @override
  Widget build(BuildContext context) =>
      SettingsProjection<SuperChatStyle>.builder(
        keys: SuperChatPreferences.keys,
        read: SuperChatPreferences.read,
        builder: (context, style) {
          final title = tr('pages.setting.pages.fullscreen_sc.text_69db2199');
          return SimpleScaffold(
            appBar: AppBar(
              title: Row(
                children: [
                  Flexible(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Semantics(
                    label: title,
                    child: Switch(
                      value: style.enabled,
                      onChanged: (enabled) => saveLocalChange(
                        () => prefs.write(K.enableFullScreenSC.to(enabled)),
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: _reset,
                  child: Text(
                    tr('pages.setting.pages.fullscreen_sc.text_cb5d682b'),
                  ),
                ),
              ],
            ),
            body: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, bounds) => Stack(
                  children: [
                    Positioned.fill(
                      child: Padding(
                        padding: const EdgeInsets.only(
                          left: 25 - FloatingChatFrame.inset,
                          bottom: 25,
                        ),
                        child: LayoutBuilder(
                          builder: (context, area) => Align(
                            alignment: Alignment.bottomLeft,
                            child: Reveal(
                              visible: style.enabled,
                              alignment: Alignment.bottomLeft,
                              child: _card(
                                style,
                                math.max(
                                  0,
                                  area.maxWidth - 2 * FloatingChatFrame.inset,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      right: 0,
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: math.min(400, bounds.maxWidth),
                          maxHeight: bounds.maxHeight * .55,
                        ),
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 10,
                              thumbSize: const WidgetStatePropertyAll(
                                Size(4, 25),
                              ),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ratio(
                                  K.fullScreenSCOpacity,
                                  style.opacity,
                                  (n) => tr(
                                    'pages.setting.pages.fullscreen_sc.text_71e764dd',
                                    [n],
                                  ),
                                ),
                                _ratio(
                                  K.fullScreenSCScale,
                                  style.scale,
                                  (n) => tr(
                                    'pages.setting.pages.fullscreen_sc.text_d791e486',
                                    [n],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      );

  Widget _ratio(DoubleKey key, double value, String Function(String) label) {
    final low = key.min!, high = key.max!;
    return SettingsSlider(
      key: ValueKey(key),
      value: value,
      min: low.toDouble(),
      max: high.toDouble(),
      padding: EdgeInsets.zero,
      divisions: key.divisionsFor(low, high),
      formatValue: key.format,
      onPreview: (v) =>
          _preview(key, key.normalize(v) == value ? null : key.normalize(v)),
      onCommit: (v) => _commit(key, key.normalize(v), key.to(v)),
      layout: (context, current, control) {
        final description = label(key.format(current));
        final caption = Text(description);
        final slider = Semantics(label: description, child: control);
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth <
                MediaQuery.textScalerOf(context).scale(16) * 20) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [caption, slider],
              );
            }
            return Row(
              children: [
                Expanded(flex: 3, child: caption),
                Expanded(flex: 7, child: slider),
              ],
            );
          },
        );
      },
    );
  }

  Widget _card(SuperChatStyle saved, double limit) => ValueListenableBuilder(
    valueListenable: _draft,
    child: IgnorePointer(
      child: RepaintBoundary(
        child: SuperChatCard(item: _sample, persistentSC: true),
      ),
    ),
    builder: (context, values, child) {
      final SuperChatStyle style = (
        enabled: saved.enabled,
        width: math.min(limit, values[K.fullScreenSCWidth] ?? saved.width),
        scale: values[K.fullScreenSCScale] ?? saved.scale,
        opacity: values[K.fullScreenSCOpacity] ?? saved.opacity,
      );
      final colors = ColorScheme.of(context);
      return FloatingChatFrame(
        card: FloatingChatCard(style: style, limit: limit, child: child!),
        resize: limit <= SuperChatPreferences.minWidth
            ? null
            : HorizontalAdjustment(
                key: const ValueKey('super-chat-width'),
                label: tr('pages.setting.pages.fullscreen_sc.cardWidth'),
                value: style.width,
                min: SuperChatPreferences.minWidth,
                max: limit,
                step: 8,
                unitsPerPixel: 1 / style.scale,
                onChanged: (v) => _preview(K.fullScreenSCWidth, v),
                onCancel: () => _preview(K.fullScreenSCWidth, null),
                onCommit: (v) =>
                    _commit(K.fullScreenSCWidth, v, K.fullScreenSCWidth.to(v)),
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.secondaryContainer.withValues(alpha: .8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        CustomIcons.open_in_full_rotate_45,
                        size: 18,
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
              ),
      );
    },
  );
}
