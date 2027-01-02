import 'dart:convert';

import 'package:flutter/services.dart' show Clipboard;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/rules/kazumi_builtin.dart';
import 'package:pilinarafuture/utils/rules/rule_model.dart';
import 'package:pilinarafuture/utils/rules/rule_repo.dart';
import 'package:pilinarafuture/utils/utils.dart';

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
        SmartDialog.showToast(
          tr('pages.custom_rules.view.showtoast_9129dfef', [added]),
        );
      }
    } catch (_) {
      await KazumiBuiltin.markTried();
    }
  }

  Future<void> _syncBuiltin() async {
    SmartDialog.showLoading<void>(
      msg: tr('pages.custom_rules.view.msg_6db6ff4a'),
    );
    try {
      final added = await KazumiBuiltin.sync();
      await SmartDialog.dismiss<void>();
      _load();
      SmartDialog.showToast(
        added > 0
            ? tr('pages.custom_rules.view.showtoast_9eb8ec7f', [added])
            : tr('pages.custom_rules.view.showtoast_e318b2de', [_rules.length]),
      );
    } catch (e) {
      await SmartDialog.dismiss<void>();
      SmartDialog.showToast(
        tr('pages.custom_rules.view.showtoast_feb5e41b', [e]),
      );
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
      return tr('pages.custom_rules.view.validate_2b27f606', [
        r.api,
        AnimeRule.apiLevel,
      ]);
    }
    if (missing.isEmpty) {
      return tr('pages.custom_rules.view.validate_be614370', [
        r.api,
        r.searchMode,
      ]);
    }
    return tr('pages.custom_rules.view.validate_8483385a', [missing.join('、')]);
  }

  Future<void> _save() => RuleRepo.save(_rules.map((e) => e.toMap()).toList());

  Future<void> _importFromClipboard() async {
    try {
      final data = await Clipboard.getData('text/plain');
      final text = data?.text?.trim();
      if (text == null || text.isEmpty) {
        SmartDialog.showToast(tr('pages.custom_rules.view.showtoast_747c27df'));
        return;
      }
      _import(text);
    } catch (e) {
      SmartDialog.showToast(
        tr('pages.custom_rules.view.showtoast_7c8ce090', [e]),
      );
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
    SmartDialog.showToast(
      added > 0
          ? tr('pages.custom_rules.view.showtoast_64bcb184', [added])
          : tr('pages.custom_rules.view.showtoast_215fa2e0'),
    );
  }

  void _export() {
    Utils.copyText(
      const JsonEncoder.withIndent('  ')
          .convert(_rules.map((e) => e.toMap()).toList()),
    );
    SmartDialog.showToast(tr('pages.custom_rules.view.showtoast_3e674175'));
  }

  Future<void> _clear() async {
    _rules.clear();
    await _save();
    setState(() {});
    SmartDialog.showToast(tr('pages.custom_rules.view.showtoast_21a465d1'));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(title: Text(tr('pages.custom_rules.view.text_3a161c6a'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              tr('pages.custom_rules.view.text_01c455ec'),
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          AppListTile(
            leading: const Icon(Icons.cloud_sync_outlined),
            title: Text(tr('pages.custom_rules.view.text_e44830cf')),
            subtitle: Text(
              tr('pages.custom_rules.view.text_04e83aec'),
              style: const TextStyle(fontSize: 12),
            ),
            onTap: _syncBuiltin,
          ),
          AppListTile(
            leading: const Icon(Icons.search_outlined),
            title: Text(tr('pages.custom_rules.view.text_0ef30786')),
            subtitle: Text(
              tr('pages.custom_rules.view.text_a227bf48'),
              style: const TextStyle(fontSize: 12),
            ),
            onTap: () => nav.open<void>(RouteId.ruleSearch),
          ),
          AppListTile(
            leading: const Icon(Icons.content_paste_outlined),
            title: Text(tr('pages.custom_rules.view.text_7eb31818')),
            onTap: _importFromClipboard,
          ),
          AppListTile(
            leading: const Icon(Icons.file_download_outlined),
            title: Text(tr('pages.custom_rules.view.text_3548ce22')),
            onTap: _export,
          ),
          AppListTile(
            leading: const Icon(Icons.delete_forever_outlined),
            title: Text(tr('pages.custom_rules.view.text_71693d1c')),
            onTap: _clear,
          ),
          const Divider(height: 1),
          if (_rules.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Text(
                  tr('pages.custom_rules.view.text_5df126d1'),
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
    return AppListTile(
      leading: const Icon(Icons.extension_outlined),
      title: Text(rule.name),
      subtitle: Text(
        '${rule.version.isEmpty ? '' : tr('pages.custom_rules.view.text_c23e3279', [rule.version])}${rule.baseURL}\n'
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
