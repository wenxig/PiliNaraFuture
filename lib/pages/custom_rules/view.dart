import 'package:pilinarafuture/router/navigation.dart';
import 'dart:convert';

import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/utils/rules/rule_model.dart';
import 'package:pilinarafuture/utils/rules/kazumi_builtin.dart';
import 'package:pilinarafuture/utils/rules/rule_repo.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:flutter/services.dart' show Clipboard;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart' hide ListTile;

/// 自定义规则源（Kazumi 规则 JSON 兼容）+ 多源规则执行引擎入口。
///
/// 0.2.0-beta：**内置 Kazumi 官方规则仓库** Predidit/KazumiRules（MIT），
/// 首次打开且本地无规则时自动同步一次，也可随时手动刷新；同步来的规则
/// 与手工导入共用同一 RuleRepo。仍支持单条 JSON、JSON 数组、kazumi://
/// 链接（可含 base64）。引擎：HTTP + 受限 XPath / JSONPath，搜索 → 选集 → 播放页。
class CustomRulesPage extends StatefulWidget {
  const CustomRulesPage({super.key});

  @override
  State<CustomRulesPage> createState() => _CustomRulesPageState();
}

class _CustomRulesPageState extends State<CustomRulesPage> {
  static const List<String> _required = <String>[
    'name',
    'baseURL',
    'searchURL',
    'searchList',
    'searchName',
    'searchResult',
  ];

  final List<AnimeRule> _rules = <AnimeRule>[];

  @override
  void initState() {
    super.initState();
    _load();
    _autoSync();
  }

  /// 内置 Kazumi：本地一条规则都没有时，自动同步官方规则仓库一次。
  /// 失败不弹窗打扰，用户可手动点「同步」重试。
  Future<void> _autoSync() async {
    if (KazumiBuiltin.tried || RuleRepo.all().isNotEmpty) return;
    try {
      final added = await KazumiBuiltin.sync();
      _load();
      if (added > 0) {
        SmartDialog.showToast('已内置同步 Kazumi 规则 $added 条');
      }
    } catch (_) {
      await KazumiBuiltin.markTried();
    }
  }

  Future<void> _syncBuiltin() async {
    SmartDialog.showLoading(msg: '同步 Kazumi 规则仓库...');
    try {
      final added = await KazumiBuiltin.sync();
      await SmartDialog.dismiss();
      _load();
      SmartDialog.showToast(
        added > 0 ? '新增 $added 条规则，立即生效' : '已是最新，共 ${_rules.length} 条',
      );
    } catch (e) {
      await SmartDialog.dismiss();
      SmartDialog.showToast('同步失败：$e');
    }
  }

  void _load() {
    _rules
      ..clear()
      ..addAll(RuleRepo.all());
    if (mounted) setState(() {});
  }

  String _validate(AnimeRule r) {
    final m = r.toMap();
    // API 型规则用 searchApiConfig，不强求 XPath 的 searchList 等字段。
    final isApi =
        r.searchMode.toLowerCase().contains('api') ||
        r.searchApiConfig.isNotEmpty;
    final required = isApi
        ? const <String>['name', 'baseURL', 'searchURL']
        : _required;
    final missing = <String>[
      for (final k in required)
        if ((m[k] ?? '').toString().trim().isEmpty) k,
    ];
    if (r.requiresNewerClient) {
      return '需要更新客户端（规则 api ${r.api} > 支持 ${AnimeRule.apiLevel}）';
    }
    if (missing.isEmpty) {
      return '✓ 格式完整 · api ${r.api} · ${r.searchMode}';
    }
    return '缺字段：${missing.join('、')}';
  }

  Future<void> _save() => RuleRepo.save(_rules.map((e) => e.toMap()).toList());

  Future<void> _importFromClipboard() async {
    try {
      final data = await Clipboard.getData('text/plain');
      final text = data?.text?.trim();
      if (text == null || text.isEmpty) {
        SmartDialog.showToast('剪贴板是空的');
        return;
      }
      _import(text);
    } catch (e) {
      SmartDialog.showToast('读取剪贴板失败：$e');
    }
  }

  void _import(String rawText) {
    var text = rawText.trim();
    if (text.startsWith('kazumi://')) {
      text = text.substring('kazumi://'.length).trim();
      try {
        text = utf8.decode(base64.decode(text));
      } catch (_) {}
    }
    final dynamic decoded = jsonDecode(text);
    final List<dynamic> items = decoded is List ? decoded : <dynamic>[decoded];
    var added = 0;
    for (final item in items) {
      if (item is! Map) continue;
      final rule = AnimeRule.fromMap(Map<String, dynamic>.from(item));
      if (rule.name.trim().isEmpty) continue;
      _rules.removeWhere((r) => r.name == rule.name);
      _rules.add(rule);
      added++;
    }
    _save();
    setState(() {});
    SmartDialog.showToast(added > 0 ? '已导入 $added 条规则，立即生效' : '没有识别到有效规则');
  }

  void _export() {
    Utils.copyText(
      const JsonEncoder.withIndent('  ')
          .convert(_rules.map((e) => e.toMap()).toList()),
    );
    SmartDialog.showToast('规则 JSON 已复制到剪贴板');
  }

  Future<void> _clear() async {
    _rules.clear();
    await _save();
    setState(() {});
    SmartDialog.showToast('已清空，立即生效');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(title: const Text('自定义规则源')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              '内置 Kazumi 官方规则仓库 Predidit/KazumiRules（MIT），首次打开自动同步。\n'
              '引擎已内置：HTTP + 受限 XPath / JSONPath，搜索、选集、取播放页。\n'
              '也支持单条 JSON、JSON 数组、kazumi:// 链接（可含 base64）自己导入。',
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.cloud_sync_outlined),
            title: const Text('同步内置 Kazumi 规则仓库'),
            subtitle: const Text(
              'Predidit/KazumiRules · 首次打开自动同步，可手动刷新',
              style: TextStyle(fontSize: 12),
            ),
            onTap: _syncBuiltin,
          ),
          ListTile(
            leading: const Icon(Icons.search_outlined),
            title: const Text('搜索测试（跑规则）'),
            subtitle: const Text(
              '并发执行全部已导入规则，看搜索 / 选集结果',
              style: TextStyle(fontSize: 12),
            ),
            onTap: () => nav.open(RouteId.ruleSearch),
          ),
          ListTile(
            leading: const Icon(Icons.content_paste_outlined),
            title: const Text('从剪贴板导入'),
            onTap: _importFromClipboard,
          ),
          ListTile(
            leading: const Icon(Icons.file_download_outlined),
            title: const Text('导出全部规则（复制 JSON）'),
            onTap: _export,
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever_outlined),
            title: const Text('清空全部规则'),
            onTap: _clear,
          ),
          const Divider(height: 1),
          if (_rules.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Text(
                  '还没有规则',
                  style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                ),
              ),
            )
          else
            for (var i = 0; i < _rules.length; i++)
              _ruleTile(_rules[i], i, theme),
        ],
      ),
    );
  }

  Widget _ruleTile(AnimeRule rule, int index, ThemeData theme) {
    return ListTile(
      leading: const Icon(Icons.extension_outlined),
      title: Text(rule.name),
      subtitle: Text(
        '${rule.version.isEmpty ? '' : 'v${rule.version} · '}${rule.baseURL}\n'
        '${_validate(rule)}',
        style: TextStyle(
          fontSize: 12,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
      isThreeLine: true,
      trailing: IconButton(
        icon: const Icon(Icons.close, size: 18),
        onPressed: () async {
          _rules.removeAt(index);
          await _save();
          setState(() {});
        },
      ),
    );
  }
}
