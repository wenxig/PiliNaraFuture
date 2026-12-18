import 'dart:convert';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/services/ai_reply/feedback.dart';
import 'package:pilinarafuture/services/ai_reply/filter.dart';
import 'package:pilinarafuture/services/ai_reply/model.dart';

class AiReplySetting extends StatefulWidget {
  const AiReplySetting({super.key});

  @override
  State<AiReplySetting> createState() => _AiReplySettingState();
}

class _AiReplySettingState extends State<AiReplySetting> {
  final filter = ReplyFilter.instance;
  final records = ReplyFeedback.records;
  bool exporting = false;

  Future<void> _editThreshold(String key, String title) async {
    final config = filter.config;
    final current = config[key] as int;
    final min = key == 'textHighThreshold'
        ? (config['textLowThreshold'] as int) + 1
        : 0;
    final max = key == 'textLowThreshold'
        ? (config['textHighThreshold'] as int) - 1
        : 100;
    var value = current;
    final result = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('$value%'),
              Slider(
                min: min.toDouble(),
                max: max.toDouble(),
                divisions: max > min ? max - min : null,
                value: value.toDouble(),
                onChanged: max == min
                    ? null
                    : (next) => setDialogState(() => value = next.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, value),
              child: const Text('保存'),
            ),
          ],
        ),
      ),
    );
    if (result != null) await filter.update({key: result});
  }

  Future<void> _pickBaseline(String current) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: DateTime.parse(current),
      firstDate: DateTime(1900),
      lastDate: DateTime(9999, 12, 31),
    );
    if (selected != null) {
      await filter.update({
        'baselineDate': selected.toIso8601String().split('T').first,
      });
    }
  }

  Future<void> _export() async {
    setState(() => exporting = true);
    try {
      await ReplyFeedback.exportToFile();
    } catch (error) {
      SmartDialog.showToast('导出失败：$error');
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = filter.model;
    return Scaffold(
      appBar: AppBar(title: const Text('AI 评论过滤')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: filter,
          builder: (context, _) {
            final config = filter.config;
            return ListView(
              children: [
                ListTile(
                  title: const Text('过滤预设'),
                  subtitle: const Text('选择检测顺序和阈值'),
                  trailing: DropdownButton<String>(
                    value: config['preset'] as String,
                    items: ReplyFilter.presets.keys
                        .map(
                          (name) =>
                              DropdownMenuItem(value: name, child: Text(name)),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) filter.selectPreset(value);
                    },
                  ),
                ),
                if (config['preset'] == '自定义') ...[
                  const ListTile(title: Text('自定义规则顺序'), dense: true),
                  ReorderableListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    onReorderItem: (oldIndex, newIndex) {
                      final rules = (config['customRules'] as List)
                          .cast<String>()
                          .toList();
                      final rule = rules.removeAt(oldIndex);
                      rules.insert(newIndex, rule);
                      filter.reorderCustomRules(rules);
                    },
                    children: [
                      for (final key
                          in (config['customRules'] as List).cast<String>())
                        ListTile(
                          key: ValueKey(key),
                          title: Text(
                            {
                              'text': '正文判定',
                              'username': '用户名判定',
                              'image': '头像判定',
                            }[key]!,
                          ),
                          trailing: const Icon(Icons.drag_handle),
                        ),
                    ],
                  ),
                ],
                SwitchListTile(
                  title: const Text('启用 AI 评论过滤'),
                  subtitle: Text(
                    ReplyFilter.supported
                        ? '按所选预设过滤评论，点击评论旁的 AI 率可查看各项检测结果'
                        : '当前设备架构缺少推理库，可手动标记评论',
                  ),
                  value: filter.enabled,
                  onChanged: ReplyFilter.supported
                      ? (value) => filter.update({'enabled': value})
                      : null,
                ),
                SwitchListTile(
                  title: const Text('启用时间基线'),
                  subtitle: const Text('AI 过滤开启时，早于基线日期的评论直接放行'),
                  value: config['baselineEnabled'] as bool,
                  onChanged: (value) =>
                      filter.update({'baselineEnabled': value}),
                ),
                ListTile(
                  title: const Text('基线日期'),
                  trailing: Text(config['baselineDate'] as String),
                  enabled: config['baselineEnabled'] as bool,
                  onTap: () => _pickBaseline(config['baselineDate'] as String),
                ),
                SwitchListTile(
                  title: const Text('跟随外部保留规则'),
                  subtitle: const Text('白名单和命中 UP 主保留规则的评论只显示正文评分，不会被 AI 过滤'),
                  value: config['followRetention'] as bool,
                  onChanged: (value) =>
                      filter.update({'followRetention': value}),
                ),
                ListTile(
                  title: const Text('正文复核阈值'),
                  subtitle: const Text('不超过此值时保留评论'),
                  trailing: Text('${config['textLowThreshold']}%'),
                  onTap: () => _editThreshold('textLowThreshold', '正文复核阈值'),
                ),
                ListTile(
                  title: const Text('正文直接过滤阈值'),
                  subtitle: const Text('超过此值时直接过滤评论'),
                  trailing: Text('${config['textHighThreshold']}%'),
                  onTap: () => _editThreshold('textHighThreshold', '正文直接过滤阈值'),
                ),
                ListTile(
                  title: const Text('头像匹配阈值'),
                  subtitle: const Text('用户名不匹配后，超过此值时过滤评论'),
                  trailing: Text('${config['imageThreshold']}%'),
                  onTap: () => _editThreshold('imageThreshold', '头像匹配阈值'),
                ),
                const Divider(),
                const ListTile(
                  title: Text('模型下载管理'),
                  dense: true,
                ),
                const ListTile(
                  title: Text('正文与用户名模型'),
                  subtitle: Text(
                    'Anti-DeepSeek ${ReplyAvatarModel.version} · 随应用安装',
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: model.progress,
                  builder: (context, progress, _) {
                    final installed = model.installed.value;
                    return ListTile(
                      title: const Text('头像编码器'),
                      subtitle: Text(
                        progress != null
                            ? '下载与校验中 · ${(progress * 100).round()}%'
                            : installed
                            ? '已安装 · 85 MiB'
                            : '按需下载 · 85 MiB',
                      ),
                      trailing: IconButton(
                        tooltip: installed ? '移除模型' : '下载模型',
                        icon: Icon(
                          installed
                              ? Icons.delete_outline
                              : Icons.download_outlined,
                        ),
                        onPressed: !ReplyFilter.supported || progress != null
                            ? null
                            : () async {
                                try {
                                  if (installed) {
                                    await model.remove();
                                  } else {
                                    await model.download();
                                  }
                                } catch (error) {
                                  SmartDialog.showToast('模型管理失败：$error');
                                }
                              },
                      ),
                    );
                  },
                ),
                const Divider(),
                SwitchListTile(
                  title: const Text('记录 AI 处理日志'),
                  subtitle: const Text('保留本次运行最近 100 条结果和评论原文'),
                  value: config['logging'] as bool,
                  onChanged: (value) => filter.update({'logging': value}),
                ),
                ListTile(
                  title: const Text('AI 处理日志'),
                  subtitle: const Text('查看评论原文和各阶段模型结果'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => const _LogPage()),
                  ),
                ),
                FutureBuilder(
                  future: records,
                  builder: (context, result) {
                    final box = result.data;
                    return StreamBuilder(
                      stream: box?.watch(),
                      builder: (context, _) {
                        final count = box?.length ?? 0;
                        return ListTile(
                          leading: const Icon(Icons.archive_outlined),
                          title: const Text('帮助我们改进模型'),
                          subtitle: Text(
                            result.hasError
                                ? '读取记录失败：${result.error}'
                                : '共 $count 条标记。导出包含评论、作者和决策快照的 ZIP 后清空已导出记录，并打开 Issue 供你上传。',
                          ),
                          enabled: count > 0 && !exporting,
                          onTap: _export,
                        );
                      },
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _LogPage extends StatelessWidget {
  const _LogPage();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('AI 处理日志')),
    body: ValueListenableBuilder(
      valueListenable: ReplyFilter.instance.logs,
      builder: (context, logs, _) => logs.isEmpty
          ? const Center(child: Text('暂无处理日志'))
          : ListView.builder(
              itemCount: logs.length,
              itemBuilder: (context, index) {
                final entry = logs[index];
                final comment = entry['comment'] is Map
                    ? Map<String, dynamic>.from(entry['comment'] as Map)
                    : <String, dynamic>{};
                final text = comment['text']?.toString() ?? '';
                final username = comment['username']?.toString() ?? '';
                final confidence = (entry['confidence'] as num?)
                    ?.toStringAsFixed(1);
                final decisions = entry['decisions'] is Map
                    ? Map<String, dynamic>.from(entry['decisions'] as Map)
                    : <String, dynamic>{};
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '评论 ${entry['rpid']} · ${entry['filtered'] == true ? '已过滤' : '已保留'}',
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${entry['time']} · 正文置信度 ${confidence == null ? '不可用' : '$confidence%'} · ${entry['reason'] ?? ''}',
                        ),
                        if (username.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Text('用户：$username'),
                        ],
                        const SizedBox(height: 8),
                        SelectableText(text.isEmpty ? '（无正文）' : text),
                        const SizedBox(height: 10),
                        SelectableText(
                          const JsonEncoder.withIndent('  ').convert(decisions),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    ),
  );
}
