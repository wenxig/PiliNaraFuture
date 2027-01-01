import 'dart:io';

import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/color_picker.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/domain/rgb.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/widgets/settings_slider.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/font_utils.dart';

class ArticleReadingSettings {
  const ArticleReadingSettings({
    this.fontSize = 17,
    this.lineHeight = 1.5,
    this.paragraphSpacing = 16,
    this.pageMargin = 24,
    this.fontFamily,
    this.lightBackground,
    this.darkBackground,
  });

  static Map<String, String> get bundledFonts => {
    'LXGWNeoZhiSongPlus': tr('article.font.LXGWNeoZhiSongPlus'),
    'LXGWNeoXiHeiPlus': tr('article.font.LXGWNeoXiHeiPlus'),
  };

  final double fontSize;
  final double lineHeight;
  final double paragraphSpacing;
  final double pageMargin;
  final String? fontFamily;
  final Color? lightBackground;
  final Color? darkBackground;

  static Map<String, Color> get lightBackgrounds => {
    tr('article.background.fff5ead5'): const Color(0xFFF5EAD5),
    tr('article.background.fff2e2c2'): const Color(0xFFF2E2C2),
    tr('article.background.ffcce8cf'): const Color(0xFFCCE8CF),
    tr('article.background.ffe9e9e7'): const Color(0xFFE9E9E7),
    tr('article.background.ffffffff'): const Color(0xFFFFFFFF),
  };
  static Map<String, Color> get darkBackgrounds => {
    tr('article.background.ff202124'): const Color(0xFF202124),
    tr('article.background.ff29241f'): const Color(0xFF29241F),
    tr('article.background.ff18251f'): const Color(0xFF18251F),
    tr('article.background.ff000000'): const Color(0xFF000000),
  };

  Color? backgroundFor(Brightness brightness) =>
      brightness == Brightness.light ? lightBackground : darkBackground;

  static Color readableOn(Color background, Color preferred) {
    final a = background.computeLuminance() + .05;
    final b = Color.alphaBlend(preferred, background).computeLuminance() + .05;
    if ((a > b ? a / b : b / a) >= 4.5) return preferred;
    return background.computeLuminance() > .179 ? Colors.black : Colors.white;
  }

  ThemeData readerTheme(ThemeData base) {
    final background = backgroundFor(base.brightness);
    if (background == null) return base;
    final brightness = background.computeLuminance() > .179
        ? Brightness.light
        : Brightness.dark;
    final foreground = readableOn(
      background,
      brightness == Brightness.light
          ? const Color(0xFF29251F)
          : const Color(0xFFE5E2DC),
    );
    final generated = ColorScheme.fromSeed(
      seedColor: base.colorScheme.primary,
      brightness: brightness,
    );
    final scheme = generated.copyWith(
      surface: background,
      surfaceDim: background,
      surfaceBright: background,
      surfaceContainerLowest: background,
      surfaceContainerLow: background,
      surfaceContainer: background,
      surfaceContainerHigh: background,
      surfaceContainerHighest: background,
      onSurface: foreground,
      onSurfaceVariant: foreground,
      onInverseSurface: background,
      outline: readableOn(background, generated.outline),
      primary: readableOn(background, generated.primary),
      onPrimary: background,
      secondary: readableOn(background, generated.secondary),
      onSecondary: background,
    );
    final overlay =
        (brightness == Brightness.dark
                ? SystemUiOverlayStyle.light
                : SystemUiOverlayStyle.dark)
            .copyWith(
              statusBarColor: background,
              systemNavigationBarColor: background,
              systemNavigationBarDividerColor: background,
              systemStatusBarContrastEnforced: false,
              systemNavigationBarContrastEnforced: false,
            );
    return base.copyWith(
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: foreground.withValues(alpha: .15),
      textTheme: base.textTheme.apply(
        bodyColor: foreground,
        displayColor: foreground,
      ),
      iconTheme: base.iconTheme.copyWith(color: foreground),
      appBarTheme: base.appBarTheme.copyWith(
        backgroundColor: background,
        foregroundColor: foreground,
        titleTextStyle: base.appBarTheme.titleTextStyle?.copyWith(
          color: foreground,
        ),
        toolbarTextStyle: base.appBarTheme.toolbarTextStyle?.copyWith(
          color: foreground,
        ),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        systemOverlayStyle: overlay,
        iconTheme: IconThemeData(color: foreground),
        actionsIconTheme: IconThemeData(color: foreground),
      ),
      popupMenuTheme: base.popupMenuTheme.copyWith(
        color: background,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStatePropertyAll(
          (base.popupMenuTheme.labelTextStyle?.resolve(const <WidgetState>{}) ??
                  const TextStyle())
              .copyWith(color: foreground),
        ),
      ),
      dialogTheme: base.dialogTheme.copyWith(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: base.dialogTheme.titleTextStyle?.copyWith(
          color: foreground,
        ),
        contentTextStyle: base.dialogTheme.contentTextStyle?.copyWith(
          color: foreground,
        ),
      ),
      cardTheme: base.cardTheme.copyWith(
        color: background,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButtonTheme: base.floatingActionButtonTheme.copyWith(
        backgroundColor: background,
        foregroundColor: foreground,
      ),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(
        backgroundColor: background,
        modalBackgroundColor: background,
        surfaceTintColor: Colors.transparent,
      ),
    );
  }

  static bool _licensesRegistered = false;

  static void _registerFontLicenses() {
    if (_licensesRegistered) return;
    _licensesRegistered = true;
    LicenseRegistry.addLicense(() async* {
      final instructions = await rootBundle.loadString(
        'assets/fonts/IPA-REPLACEMENT.txt',
      );
      for (final name in ['LxgwNeoZhiSong', 'LxgwNeoXiHei']) {
        final license = await rootBundle.loadString(
          'assets/fonts/$name-LICENSE.md',
        );
        yield LicenseEntryWithLineBreaks([name], '$license\n\n$instructions');
      }
    });
  }

  static ArticleReadingSettings load() {
    _registerFontLicenses();
    final value = prefs.stored(K.articleReadingSettings);
    final data = value ?? const {};
    double number(String key, double fallback, double min, double max) {
      final value = data[key];
      return value is num && value.isFinite
          ? value.toDouble().clamp(min, max)
          : fallback;
    }

    Color? color(String key) {
      final value = data[key];
      return value is int && value >= 0 && value <= 0xFFFFFFFF
          ? Color(0xFF000000 | (value & 0xFFFFFF))
          : null;
    }

    final family = data['fontFamily'];
    return ArticleReadingSettings(
      lightBackground: color('lightBackground'),
      darkBackground: color('darkBackground'),
      fontSize: number('fontSize', 17, 12, 32),
      lineHeight: number('lineHeight', 1.5, 1.0, 2.5),
      paragraphSpacing: number('paragraphSpacing', 16, 0, 32),
      pageMargin: number('pageMargin', 24, 0, 48),
      fontFamily:
          family is String &&
              (bundledFonts.containsKey(family) ||
                  FontUtils.customFonts.containsKey(family) &&
                      File(FontUtils.customFonts[family]!).existsSync())
          ? family
          : null,
    );
  }

  TextStyle get textStyle =>
      TextStyle(fontSize: fontSize, height: lineHeight, fontFamily: fontFamily);

  Future<void> save() => prefs.write(
    K.articleReadingSettings.to({
      'fontSize': fontSize,
      'lineHeight': lineHeight,
      'paragraphSpacing': paragraphSpacing,
      'pageMargin': pageMargin,
      'fontFamily': fontFamily,
      'lightBackground': lightBackground?.toARGB32(),
      'darkBackground': darkBackground?.toARGB32(),
    }),
  );
}

class ArticleReadingSettingsPanel extends StatefulWidget {
  const ArticleReadingSettingsPanel({
    super.key,
    required this.settings,
    required this.onChanged,
    this.onSpeechSettings,
  });

  final ArticleReadingSettings settings;
  final ValueChanged<ArticleReadingSettings> onChanged;
  final VoidCallback? onSpeechSettings;

  @override
  State<ArticleReadingSettingsPanel> createState() =>
      _ArticleReadingSettingsPanelState();
}

class _ArticleReadingSettingsPanelState
    extends State<ArticleReadingSettingsPanel> {
  late ArticleReadingSettings settings = widget.settings;
  bool importing = false;

  void update({double? size, double? height, double? spacing, double? margin}) {
    setState(
      () => settings = ArticleReadingSettings(
        fontSize: size ?? settings.fontSize,
        lineHeight: height ?? settings.lineHeight,
        paragraphSpacing: spacing ?? settings.paragraphSpacing,
        pageMargin: margin ?? settings.pageMargin,
        fontFamily: settings.fontFamily,
        lightBackground: settings.lightBackground,
        darkBackground: settings.darkBackground,
      ),
    );
  }

  void apply(ArticleReadingSettings value) {
    setState(() => settings = value);
    widget.onChanged(value);
  }

  Future<void> selectFont(String family) async {
    apply(
      ArticleReadingSettings(
        fontSize: settings.fontSize,
        lineHeight: settings.lineHeight,
        paragraphSpacing: settings.paragraphSpacing,
        pageMargin: settings.pageMargin,
        fontFamily: family.isEmpty ? null : family,
        lightBackground: settings.lightBackground,
        darkBackground: settings.darkBackground,
      ),
    );
    if (family.isNotEmpty) await FontUtils.loadFontIfNecessary(family);
    if (mounted && settings.fontFamily == family) setState(() {});
  }

  Future<void> importFont() async {
    setState(() => importing = true);
    try {
      final family = await FontUtils.pickFonts();
      if (mounted && family != null) await selectFont(family);
    } finally {
      if (mounted) setState(() => importing = false);
    }
  }

  void selectBackground(Brightness mode, Color? color) {
    apply(
      ArticleReadingSettings(
        fontSize: settings.fontSize,
        lineHeight: settings.lineHeight,
        paragraphSpacing: settings.paragraphSpacing,
        pageMargin: settings.pageMargin,
        fontFamily: settings.fontFamily,
        lightBackground: mode == Brightness.light
            ? color
            : settings.lightBackground,
        darkBackground: mode == Brightness.dark
            ? color
            : settings.darkBackground,
      ),
    );
  }

  Widget backgroundSection(Brightness mode) {
    final isLight = mode == Brightness.light;
    final selected = settings.backgroundFor(mode);
    final presets = isLight
        ? ArticleReadingSettings.lightBackgrounds
        : ArticleReadingSettings.darkBackgrounds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isLight
              ? tr('pages.article.widgets.reading_settings.text_6a3a6703')
              : tr('pages.article.widgets.reading_settings.text_745e95c4'),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            ChoiceChip(
              label: Text(
                tr('pages.article.widgets.reading_settings.text_2cc81348'),
              ),
              selected: selected == null,
              onSelected: (_) => selectBackground(mode, null),
            ),
            for (final preset in presets.entries)
              ChoiceChip(
                avatar: CircleAvatar(
                  backgroundColor: preset.value,
                  child: Icon(
                    Icons.circle_outlined,
                    size: 20,
                    color: ArticleReadingSettings.readableOn(
                      preset.value,
                      Colors.grey,
                    ),
                  ),
                ),
                label: Text(preset.key),
                selected: selected == preset.value,
                onSelected: (_) => selectBackground(mode, preset.value),
              ),
            ActionChip(
              label: Text(
                selected != null && !presets.containsValue(selected)
                    ? '#${Rgb24.fromArgb(selected.toARGB32()).hex.toUpperCase()}'
                    : tr(
                        'pages.article.widgets.reading_settings.text_4eafa9e9',
                      ),
              ),
              onPressed: () => showAppDialog<void>(
                context: context,
                builder: (_) => Theme(
                  data: settings.readerTheme(Theme.of(context)),
                  child: AlertDialog(
                    title: Text(
                      isLight
                          ? tr(
                              'pages.article.widgets.reading_settings.text_953ec738',
                            )
                          : tr(
                              'pages.article.widgets.reading_settings.text_46c6e84c',
                            ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
                    content: SlideColorPicker(
                      color: selected ?? presets.values.first,
                      onChanged: (color) {
                        if (mounted && color != null) {
                          selectBackground(mode, color);
                        }
                      },
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget slider(
    String label,
    double value,
    double min,
    double max,
    int divisions,
    ValueChanged<double> onChanged,
    String Function(double) display,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label  ${display(value)}'),
        SettingsSlider(
          value: value,
          min: min,
          max: max,
          divisions: divisions,
          formatValue: display,
          onPreview: onChanged,
          onCommit: (_) => widget.onChanged(settings),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final readerTheme = settings.readerTheme(Theme.of(context));
    return Theme(
      data: readerTheme,
      child: Material(
        color: readerTheme.colorScheme.surface,
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tr(
                          'pages.article.widgets.reading_settings.text_863c2a16',
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: importing
                          ? null
                          : () => apply(const ArticleReadingSettings()),
                      child: Text(
                        tr(
                          'pages.article.widgets.reading_settings.text_ba2e93e7',
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: tr(
                        'pages.article.widgets.reading_settings.tooltip_3fd47edc',
                      ),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                if (widget.onSpeechSettings != null)
                  TextButton.icon(
                    onPressed: widget.onSpeechSettings,
                    icon: const Icon(Icons.settings_voice),
                    label: Text(
                      tr(
                        'pages.article.widgets.reading_settings.text_bf87751e',
                      ),
                    ),
                  ),
                slider(
                  tr('pages.article.widgets.reading_settings.slider_f71561b5'),
                  settings.fontSize,
                  12,
                  32,
                  20,
                  (v) => update(size: v),
                  (v) => v.toStringAsFixed(0),
                ),
                slider(
                  tr('pages.article.widgets.reading_settings.slider_3a81c84f'),
                  settings.lineHeight,
                  1,
                  2.5,
                  30,
                  (v) => update(height: v),
                  (v) => tr(
                    'pages.article.widgets.reading_settings.slider_b50a497a',
                    [
                      v.toStringAsFixed(2),
                    ],
                  ),
                ),
                slider(
                  tr('pages.article.widgets.reading_settings.slider_962d09f3'),
                  settings.paragraphSpacing,
                  0,
                  32,
                  32,
                  (v) => update(spacing: v),
                  (v) => '${v.toStringAsFixed(0)} dp',
                ),
                slider(
                  tr('pages.article.widgets.reading_settings.slider_cdf5d122'),
                  settings.pageMargin,
                  0,
                  48,
                  48,
                  (v) => update(margin: v),
                  (v) => '${v.toStringAsFixed(0)} dp',
                ),
                backgroundSection(Brightness.light),
                backgroundSection(Brightness.dark),
                Text(
                  tr('pages.article.widgets.reading_settings.text_9d6ff581'),
                ),
                const SizedBox(height: 8),
                MorphDropdown<String>(
                  isExpanded: true,
                  value:
                      (ArticleReadingSettings.bundledFonts.containsKey(
                            settings.fontFamily,
                          ) ||
                          FontUtils.isCustomFont(settings.fontFamily))
                      ? settings.fontFamily
                      : '',
                  items: [
                    DropdownMenuItem(
                      value: '',
                      child: Text(
                        tr(
                          'pages.article.widgets.reading_settings.text_3132b10d',
                        ),
                      ),
                    ),
                    for (final font
                        in ArticleReadingSettings.bundledFonts.entries)
                      DropdownMenuItem(
                        value: font.key,
                        child: Text(font.value),
                      ),
                    for (final family in FontUtils.customFonts.keys)
                      DropdownMenuItem(
                        value: family,
                        child: Text(
                          FontUtils.displayName(family),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: importing ? null : (value) => selectFont(value!),
                ),
                OutlinedButton.icon(
                  onPressed: importing ? null : importFont,
                  icon: const Icon(Icons.font_download_outlined),
                  label: Text(
                    importing
                        ? tr(
                            'pages.article.widgets.reading_settings.text_f6dc1b16',
                          )
                        : tr(
                            'pages.article.widgets.reading_settings.text_27d76bef',
                          ),
                  ),
                ),
                TextButton.icon(
                  onPressed: () => showLicensePage(context: context),
                  icon: const Icon(Icons.info_outline),
                  label: Text(
                    tr('pages.article.widgets.reading_settings.text_9942020e'),
                  ),
                ),
                Container(
                  color: settings
                      .readerTheme(Theme.of(context))
                      .colorScheme
                      .surface,
                  padding: EdgeInsets.symmetric(
                    horizontal: settings.pageMargin,
                    vertical: 16,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        tr(
                          'pages.article.widgets.reading_settings.text_c96c4ded',
                        ),
                        style: settings.textStyle.copyWith(
                          color: settings
                              .readerTheme(Theme.of(context))
                              .colorScheme
                              .onSurface,
                        ),
                      ),
                      SizedBox(height: settings.paragraphSpacing),
                      Text(
                        tr(
                          'pages.article.widgets.reading_settings.text_9a1ccb97',
                        ),
                        style: settings.textStyle.copyWith(
                          color: settings
                              .readerTheme(Theme.of(context))
                              .colorScheme
                              .onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
