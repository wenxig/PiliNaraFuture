import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/numbers.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/danmaku/danmaku_font_sync_mode.dart';
import 'package:pilinarafuture/pages/setting/widgets/searchable_picker.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/settings/chat_overlay.dart';
import 'package:pilinarafuture/settings/fonts.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/visuals.dart';
import 'package:pilinarafuture/utils/font_utils.dart';

/// 弹幕字体来源（下拉内置项）；选择已导入字体时下拉值为该字体的池 key
enum DanmakuFontSource { global, system }

class FontSettingPage extends StatefulWidget {
  const FontSettingPage({super.key});

  @override
  State<FontSettingPage> createState() => _FontSettingPageState();
}

class _FontSettingPageState extends State<FontSettingPage> {
  /// 字体选择："系统默认" 用空串表示
  static const String _systemFontSentinel = '';

  /// 预览区在未选字体时使用的平台默认字体族
  ///
  /// ref [Typography._withPlatform]
  static final String? _kDefaultFontFamily = (switch (defaultTargetPlatform) {
    .iOS => Typography.whiteCupertino,
    .android || .fuchsia => Typography.whiteMountainView,
    .windows => Typography.whiteRedmond,
    .macOS => Typography.whiteRedwoodCity,
    .linux => Typography.whiteHelsinki,
  }).bodyMedium?.fontFamily;

  // ignore: deprecated_member_use
  static final _normalFontWeight = FontWeight.normal.index;

  String? _selectedFont = prefs.stored(K.appFont);
  // ignore: deprecated_member_use
  int _selectedWeight = prefs.appFontWeight.index;
  double _selectedScale = prefs.defaultTextScale;

  /// 弹幕字体选择：DanmakuFontSource 或已导入字体的池 key
  Object? _selectedDanmaku = _initialDanmakuSelection();

  late final List<String> _fonts;
  late ColorScheme colorScheme;

  static Object? _initialDanmakuSelection() {
    if (!prefs.read(K.enableCustomDanmakuFont)) {
      return DanmakuFontSource.system;
    }
    return switch (prefs.danmakuFontSyncMode) {
      DanmakuFontSyncMode.system => DanmakuFontSource.system,
      DanmakuFontSyncMode.custom =>
        prefs.customDanmakuFontFamily ?? DanmakuFontSource.global,
      _ => DanmakuFontSource.global,
    };
  }

  @override
  void initState() {
    super.initState();
    _fonts = FontUtils.getFont().toList();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
  }

  /// 应用字体菜单显示名：已导入字体显示族名，系统字体显示字体名
  String get _fontLabel {
    final font = _selectedFont;
    if (font == null) {
      return tr('pages.setting.pages.font_setting.fontlabel_04b77083');
    }
    return FontUtils.isCustomFont(font) ? FontUtils.displayName(font) : font;
  }

  /// 弹幕字体菜单显示名（跟随应用字体 / 系统默认弹幕字体 / 导入字体族名）
  String get _danmakuLabel => switch (_selectedDanmaku) {
    DanmakuFontSource.global => tr(
      'pages.setting.pages.font_setting.danmakulabel_3132b10d',
    ),
    DanmakuFontSource.system => tr(
      'pages.setting.pages.font_setting.danmakulabel_7105a4e5',
    ),
    String family => FontUtils.displayName(family),
    _ => tr('pages.setting.pages.font_setting.danmakulabel_7105a4e5'),
  };

  /// 弹幕字体实际生效的 fontFamily（跟随应用字体时取应用字体；系统默认为 null）
  String? get _danmakuFontFamily => switch (_selectedDanmaku) {
    DanmakuFontSource.global => _selectedFont,
    DanmakuFontSource.system => null,
    String family => family,
    _ => null,
  };

  void _saveFontSetting() {
    final (enable, mode, danmakuFamily) = switch (_selectedDanmaku) {
      DanmakuFontSource.global => (true, DanmakuFontSyncMode.global, null),
      String family => (true, DanmakuFontSyncMode.custom, family),
      _ => (false, DanmakuFontSyncMode.system, null),
    };

    prefs.writeChanged([
      K.appFont.optional(_selectedFont),
      K.appFontWeightV2.optional(_selectedWeight),
      K.appFontWeight.clear,
      K.defaultTextScale.to(_selectedScale),
      K.enableCustomDanmakuFont.to(enable),
      K.danmakuFontSyncMode.select(mode),
      K.customDanmakuFontFamily.optional(danmakuFamily),
    ]);

    dismissRoute(context);
    appTheme.refresh();
  }

  /// 选中后再按需装载。必须先反馈选中态再装载：
  /// 直接 await 装载会让点击在装载完成前毫无反应，看起来像没点到。
  Future<void> _loadInBackground(String fontFamily) async {
    if (!FontUtils.isCustomFont(fontFamily)) return;
    await FontUtils.loadFontIfNecessary(fontFamily);
    if (mounted) setState(() {});
  }

  Future<void> _onFontSelected(String value) async {
    final fontFamily = value.isEmpty ? null : value;
    setState(() => _selectedFont = fontFamily);
    if (fontFamily != null) await _loadInBackground(fontFamily);
  }

  Future<void> _onDanmakuSelected(Object value) async {
    setState(() => _selectedDanmaku = value);
    if (value is String) await _loadInBackground(value);
  }

  /// 导入字体文件。应用字体与弹幕字体共用同一个导入池，
  /// 区别只是导入完成后把哪一项指向新字体。
  Future<void> _importFont({required bool forDanmaku}) async {
    // loading 由 pickFonts 在文件选择器返回后自行管理
    final font = await FontUtils.pickFonts();
    if (!mounted || font == null) return;
    setState(() {
      if (forDanmaku) {
        _selectedDanmaku = font;
      } else {
        _selectedFont = font;
      }
    });
    await _loadInBackground(font);
  }

  Future<void> _removeFont(String fontFamily) async {
    await FontUtils.removeFont(fontFamily);
    if (!mounted) return;
    setState(() {
      if (_selectedFont == fontFamily) {
        _selectedFont = null;
      }
      if (_selectedDanmaku == fontFamily) {
        _selectedDanmaku = DanmakuFontSource.global;
      }
    });
  }

  Future<void> _clearFonts() async {
    SmartDialog.showLoading<void>();
    await FontUtils.clearFonts();
    SmartDialog.dismiss<void>(status: SmartStatus.loading);
    if (!mounted) return;
    setState(() {
      // 选中的是系统字体时不受影响，只回收指向导入池的选择
      if (_selectedFont != null && !_fonts.contains(_selectedFont)) {
        _selectedFont = null;
      }
      if (_selectedDanmaku is String) {
        _selectedDanmaku = DanmakuFontSource.global;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final customFonts = FontUtils.customFonts.keys.toList();
    return SimpleScaffold(
      appBar: AppBar(
        actions: [
          TextButton(
            onPressed: () => setState(() {
              _selectedFont = null;
              _selectedWeight = _normalFontWeight;
              _selectedScale = 1;
            }),
            child: Text(tr('pages.setting.pages.font_setting.text_cb5d682b')),
          ),
          TextButton(
            onPressed: _saveFontSetting,
            child: Text(tr('pages.setting.pages.font_setting.text_fac2a67a')),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: .min,
                  crossAxisAlignment: .start,
                  children: [
                    Text(
                      tr('pages.setting.pages.font_setting.text_c1433e09', [
                        PlatformUtils.isWindows
                            ? tr(
                                'pages.setting.pages.font_setting.argument_ba9b465b',
                              )
                            : PlatformUtils.isMacOS || PlatformUtils.isIOS
                            ? tr(
                                'pages.setting.pages.font_setting.argument_1b8845b3',
                              )
                            : tr(
                                'pages.setting.pages.font_setting.argument_d5bb7e93',
                              ),
                      ]),
                      style: TextStyle(
                        fontFamily: _selectedFont ?? _kDefaultFontFamily,
                        fontWeight: FontWeight.values[_selectedWeight],
                        fontSize: 14 * _selectedScale,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      tr('pages.setting.pages.font_setting.text_c89ed24f'),
                      style: TextStyle(
                        fontFamily: _danmakuFontFamily ?? _kDefaultFontFamily,
                        fontSize: 14 * _selectedScale,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildItem(
              Row(
                children: [
                  Text(
                    tr('pages.setting.pages.font_setting.text_db2347de'),
                    style: const TextStyle(fontWeight: .bold),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => _showFontPicker(customFonts),
                      child: _selectorLabel(
                        text: _fontLabel,
                        fontFamily: _selectedFont,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _actionIcon(
                    tooltip: tr(
                      'pages.setting.pages.font_setting.tooltip_bbd348fe',
                    ),
                    icon: Icons.file_open_outlined,
                    onPressed: () => _importFont(forDanmaku: false),
                  ),
                  if (customFonts.isNotEmpty)
                    _actionIcon(
                      tooltip: tr(
                        'pages.setting.pages.font_setting.tooltip_c0f84185',
                      ),
                      icon: Icons.delete_sweep_outlined,
                      onPressed: _clearFonts,
                    ),
                ],
              ),
            ),
            _buildItem(
              Row(
                children: [
                  Text(
                    tr('pages.setting.pages.font_setting.text_1c095b58'),
                    style: const TextStyle(fontWeight: .bold),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      tr('pages.setting.pages.font_setting.text_074e2c2d'),
                      style: const TextStyle(fontWeight: .w100),
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      padding: .zero,
                      value: _selectedWeight.toDouble(),
                      min: 0,
                      max: 8,
                      divisions: 8,
                      secondaryTrackValue: _normalFontWeight.toDouble(),
                      label: 'w${(_selectedWeight + 1) * 100}',
                      onChanged: (value) {
                        setState(() => _selectedWeight = value.toInt());
                      },
                    ),
                  ),
                  SizedBox(
                    width: 50,
                    child: Align(
                      alignment: .centerRight,
                      child: Text(
                        tr('pages.setting.pages.font_setting.text_eae5afc8'),
                        style: const TextStyle(fontWeight: .w900),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            _buildItem(
              Row(
                children: [
                  Text(
                    tr('pages.setting.pages.font_setting.text_9258abb7'),
                    style: const TextStyle(fontWeight: .bold),
                  ),
                  SizedBox(
                    width: 40,
                    child: Text(
                      tr('pages.setting.pages.font_setting.text_6a7339bb'),
                      style: const TextStyle(fontSize: 11.9),
                    ),
                  ),
                  Expanded(
                    child: Slider(
                      padding: .zero,
                      value: _selectedScale,
                      min: VisualSettings.minTextScale,
                      max: VisualSettings.maxTextScale,
                      divisions: 15,
                      secondaryTrackValue: 1,
                      label: _selectedScale == 1.0
                          ? tr(
                              'pages.setting.pages.font_setting.label_844b8cc8',
                            )
                          : _selectedScale.toStringAsFixed(2),
                      onChanged: (value) =>
                          setState(() => _selectedScale = value.toPrecision(2)),
                    ),
                  ),
                  SizedBox(
                    width: 50,
                    child: Align(
                      alignment: .centerRight,
                      child: Text(
                        tr('pages.setting.pages.font_setting.text_7d4ca7f4'),
                        style: const TextStyle(fontSize: 22.4),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Divider(
                height: 1,
                thickness: 1,
                color: colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                children: [
                  const Icon(Icons.subtitles_outlined, size: 18),
                  const SizedBox(width: 6),
                  Text(
                    tr('pages.setting.pages.font_setting.text_5980e454'),
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: .bold,
                      color: colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
            _buildItem(
              Row(
                children: [
                  Text(
                    tr('pages.setting.pages.font_setting.text_99dac431'),
                    style: const TextStyle(fontWeight: .bold),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StaticPopupMenuButton<Object>(
                      initialValue: _selectedDanmaku,
                      borderRadius: BorderRadius.circular(8),
                      itemBuilder: (context) => [
                        if (customFonts.isNotEmpty) ...[
                          for (final font in customFonts)
                            CustomPopupMenuItem<Object>(
                              value: font,
                              height: 40,
                              child: Text(
                                FontUtils.displayName(font),
                                style: TextStyle(fontFamily: font),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          const CustomPopupMenuDivider(height: 8),
                        ],
                        CustomPopupMenuItem<Object>(
                          value: DanmakuFontSource.global,
                          height: 40,
                          child: Text(
                            tr(
                              'pages.setting.pages.font_setting.text_3132b10d',
                            ),
                          ),
                        ),
                        CustomPopupMenuItem<Object>(
                          value: DanmakuFontSource.system,
                          height: 40,
                          child: Text(
                            tr(
                              'pages.setting.pages.font_setting.text_7105a4e5',
                            ),
                          ),
                        ),
                      ],
                      onSelected: _onDanmakuSelected,
                      child: _selectorLabel(text: _danmakuLabel),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _actionIcon(
                    tooltip: tr(
                      'pages.setting.pages.font_setting.tooltip_bbd348fe',
                    ),
                    icon: Icons.file_open_outlined,
                    onPressed: () => _importFont(forDanmaku: true),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 可搜索虚拟化字体选择器：已导入字体置顶并附移除操作，系统字体按各自族名预览
  Future<void> _showFontPicker(List<String> customFonts) async {
    final customSet = customFonts.toSet();
    final items = <SearchablePickerItem<String>>[
      for (final font in customFonts)
        SearchablePickerItem(
          value: font,
          label: FontUtils.displayName(font),
        ),
      SearchablePickerItem(
        value: _systemFontSentinel,
        label: tr('fonts.system'),
      ),
      for (final font in _fonts) SearchablePickerItem(value: font, label: font),
    ];

    final selected = await showSearchablePicker<String>(
      context: context,
      title: tr('sync.font'),
      items: items,
      selectedValue: _selectedFont ?? _systemFontSentinel,
      searchHint: tr('sync.fontSearch'),
      emptyText: tr('sync.fontEmpty'),
      itemTextStyleBuilder: (item, baseStyle) => item.value.isEmpty
          ? baseStyle
          : baseStyle.copyWith(fontFamily: item.value),
      itemTrailingBuilder: (pickerContext, item) {
        if (!customSet.contains(item.value)) return null;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
              decoration: BoxDecoration(
                color: colorScheme.outline.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '已导入',
                style: TextStyle(fontSize: 10, color: colorScheme.outline),
              ),
            ),
            IconButton(
              tooltip: tr('pages.video.post_panel.view.tooltip_6135d415'),
              icon: const Icon(Icons.close, size: 16),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints.tightFor(width: 36, height: 36),
              onPressed: () {
                Navigator.pop(pickerContext);
                _removeFont(item.value);
              },
            ),
          ],
        );
      },
    );
    if (selected != null) {
      await _onFontSelected(selected);
    }
  }

  /// 当前选中字体的显示名（字体/弹幕共用）
  Widget _selectorLabel({required String text, String? fontFamily}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(fontFamily: fontFamily, fontSize: 14),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          Icon(
            Icons.arrow_drop_down,
            size: 20,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  /// 紧凑型操作按钮（导入/清空），40x40 命中区与列表行高匹配
  Widget _actionIcon({
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon, size: 20),
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints.tightFor(width: 40, height: 40),
      onPressed: onPressed,
    );
  }

  Widget _buildItem(Widget child) {
    return Container(
      padding: const .symmetric(horizontal: 20, vertical: 5),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: colorScheme.primary.withValues(alpha: 0.3)),
        ),
      ),
      child: child,
    );
  }
}
