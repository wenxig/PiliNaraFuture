import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/pages/custom_rules/chapters.dart';
import 'package:pilinarafuture/utils/rules/rule_engine.dart';
import 'package:pilinarafuture/utils/rules/rule_repo.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

/// 多源并发搜索：把所有已导入规则同时跑一遍，按来源分组展示。
class RuleSearchPage extends StatefulWidget {
  const RuleSearchPage({super.key});

  @override
  State<RuleSearchPage> createState() => _RuleSearchPageState();
}

class _RuleSearchPageState extends State<RuleSearchPage> {
  final _kw = TextEditingController();
  final List<RuleSearchItem> _items = <RuleSearchItem>[];
  final List<String> _errors = <String>[];
  bool _busy = false;
  bool _searched = false;

  @override
  void dispose() {
    _kw.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final kw = _kw.text.trim();
    if (kw.isEmpty) {
      SmartDialog.showToast('请输入关键词');
      return;
    }
    final rules = RuleRepo.all();
    if (rules.isEmpty) {
      SmartDialog.showToast('还没有导入规则');
      return;
    }
    setState(() {
      _busy = true;
      _searched = true;
      _items.clear();
      _errors.clear();
    });

    final results = await Future.wait<List<RuleSearchItem>>(
      <Future<List<RuleSearchItem>>>[
        for (final r in rules)
          (() async {
            try {
              return await RuleEngine.search(r, kw);
            } catch (e) {
              return <RuleSearchItem>[];
            }
          })(),
      ],
      eagerError: false,
    );

    // 单独收集每个来源的错误提示
    for (var i = 0; i < rules.length; i++) {
      try {
        if (results[i].isEmpty) {
          _errors.add('${rules[i].name}：无结果');
        }
      } catch (_) {}
    }
    for (final r in results) {
      _items.addAll(r);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    SmartDialog.showToast('共 ${_items.length} 条结果');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(title: const Text('多源搜索')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _kw,
                    decoration: const InputDecoration(
                      hintText: '关键词',
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                    onSubmitted: (_) => _search(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _busy ? null : _search,
                  child: const Text('搜索'),
                ),
              ],
            ),
          ),
          if (_busy) const LinearProgressIndicator(),
          if (_errors.isNotEmpty && !_busy)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Text(
                _errors.take(3).join(' · '),
                style: TextStyle(
                  fontSize: 11,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          Expanded(
            child: _items.isEmpty
                ? Center(
                    child: Text(
                      _searched ? '没有结果' : '导入规则后在这里搜索',
                      style: TextStyle(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: _items.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final it = _items[i];
                      return ListTile(
                        leading: const Icon(Icons.movie_outlined),
                        title: Text(it.name),
                        subtitle: Text(
                          it.source,
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: const Icon(Icons.chevron_right, size: 18),
                        onTap: () => Get.to(
                          () => RuleChaptersPage(
                            rule: it.rule,
                            name: it.name,
                            url: it.url,
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
