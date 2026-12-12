import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/font_utils.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:flutter/material.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';

/// 中英文分别指定全局字体。
///
/// 实现原理见 theme_utils.dart：拉丁字体作为 fontFamily 首选，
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
      ? '系统默认'
      : (FontUtils.isCustomFont(v) ? FontUtils.displayName(v) : v);

  Future<void> _pick(bool forCjk) async {
    final chosen = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(forCjk ? '选择中文字体' : '选择英文/数字字体'),
        children: [
          SimpleDialogOption(
            onPressed: () => Get.back(result: ''),
            child: const Text('系统默认'),
          ),
          ...FontUtils.customFonts.keys.map(
            (f) => SimpleDialogOption(
              onPressed: () => Get.back(result: f),
              child: Text(FontUtils.displayName(f)),
            ),
          ),
          ..._fonts.map(
            (f) => SimpleDialogOption(
              onPressed: () => Get.back(result: f),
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
    GStorage.setting.put(SettingBoxKey.cjkFontFamily, _cjk);
    GStorage.setting.put(SettingBoxKey.latinFontFamily, _latin);
    SmartDialog.showToast('已保存，重启应用后全局生效');
    try {
      Get.back();
    } catch (_) {}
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
        title: const Text('中英文字体'),
        actions: [
          TextButton(onPressed: _save, child: const Text('保存')),
          const SizedBox(width: 12),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '分别指定全局字体：中文（CJK）用一套，英文与数字用另一套。'
              '优先级高于「字体设置」里的单一全局字体。',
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
                    '中文预览：前方高能反应 弹幕 666',
                    style: TextStyle(fontFamily: _cjk, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'English 123 ABC abc 0.5x Smooth',
                    style: TextStyle(fontFamily: _latin, fontSize: 16),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '中英混排：PiliNaraFuture · 弹幕 666',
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
          _row('中文全局字体', _cjk, () => _pick(true)),
          _row('英文/数字全局字体', _latin, () => _pick(false)),
          ListTile(
            title: const Text('字体设置（字重 / 缩放 / 弹幕字体）'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => nav.open(RouteId.fontSetting),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '提示：字体文件可在「字体设置」页导入，导入后会自动出现在此列表。'
              '若某字体不含中文字形，中文会自动回退到中文字体。',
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
