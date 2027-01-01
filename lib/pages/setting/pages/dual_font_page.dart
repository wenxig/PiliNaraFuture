import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/font_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

/// 中英文分别指定全局字体。
///
/// 拉丁字体作为 fontFamily 首选，
/// 中文字体作为 fontFamilyFallback，Flutter 按字形缺字逐字符回退。
class DualFontPage extends StatefulWidget {
  const DualFontPage({super.key});

  @override
  State<DualFontPage> createState() => _DualFontPageState();
}

class _DualFontPageState extends State<DualFontPage> {
  String? _cjk = Pref.cjkFontFamily;
  String? _latin = Pref.latinFontFamily;
  late final List<String> _fonts = FontUtils.getFont().toList();

  String _label(String? v) => v == null || v.isEmpty
      ? tr('fonts.system')
      : (FontUtils.isCustomFont(v) ? FontUtils.displayName(v) : v);

  Future<void> _pick(bool forCjk) async {
    final chosen = await showAppDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(
          forCjk
              ? tr('pages.setting.pages.dual_font_page.text_d5233199')
              : tr('pages.setting.pages.dual_font_page.text_7f6e578d'),
        ),
        children: [
          SimpleDialogOption(
            onPressed: () => finishRoute(context, ''),
            child: Text(tr('pages.setting.pages.dual_font_page.text_04b77083')),
          ),
          ...FontUtils.customFonts.keys.map(
            (f) => SimpleDialogOption(
              onPressed: () => finishRoute(context, f),
              child: Text(FontUtils.displayName(f)),
            ),
          ),
          ..._fonts.map(
            (f) => SimpleDialogOption(
              onPressed: () => finishRoute(context, f),
              child: Text(f, style: TextStyle(fontFamily: f)),
            ),
          ),
        ],
      ),
    );
    if (chosen == null) return;
    final value = chosen.isEmpty ? null : chosen;
    if (value != null && FontUtils.isCustomFont(value)) {
      try {
        await FontUtils.loadFontIfNecessary(value);
      } catch (_) {}
    }
    setState(() {
      if (forCjk) {
        _cjk = value;
      } else {
        _latin = value;
      }
    });
  }

  void _save() {
    prefs.writeAll([
      K.cjkFontFamily.optional(_cjk),
      K.latinFontFamily.optional(_latin),
    ]);
    SmartDialog.showToast(
      tr('pages.setting.pages.dual_font_page.showtoast_0d2dbbfa'),
    );
    finishRoute(context);
  }

  Widget _row(String title, String? value, VoidCallback onTap) {
    return ListTile(
      title: Text(title),
      subtitle: Text(_label(value)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('pages.setting.pages.dual_font_page.text_29b95390')),
        actions: [
          TextButton(
            onPressed: _save,
            child: Text(tr('pages.setting.pages.dual_font_page.text_a3030bf8')),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              tr('pages.setting.pages.dual_font_page.text_a1110985'),
              style: TextStyle(
                fontSize: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('pages.setting.pages.dual_font_page.text_cd1a3280'),
                    style: TextStyle(fontFamily: _cjk, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr('pages.setting.pages.dual_font_page.text_27a05674'),
                    style: TextStyle(fontFamily: _latin, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr('pages.setting.pages.dual_font_page.text_e31a0485'),
                    style: TextStyle(
                      fontFamily: _latin,
                      fontFamilyFallback: _cjk == null ? null : [_cjk!],
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ),
          _row(tr('fonts.chinese'), _cjk, () => _pick(true)),
          _row(tr('fonts.latin'), _latin, () => _pick(false)),
          ListTile(
            title: Text(tr('pages.setting.pages.dual_font_page.text_ae76471b')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => nav.open(RouteId.fontSetting),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              tr('pages.setting.pages.dual_font_page.text_039c03e6'),
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
