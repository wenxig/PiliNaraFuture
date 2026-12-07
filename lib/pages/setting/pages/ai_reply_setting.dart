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

  Future<void> _edit(bool weights) async {
    const names = {
      'threshold': '置信度阈值',
      'text': '正文',
      'username': '用户名',
      'image': '头像',
    };
    final values = {
      for (final key in weights ? ['text', 'username', 'image'] : ['threshold'])
        key: filter.config[key] as int,
    };
    final result = await showDialog<Map<String, int>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final sum = values.values.fold(0, (a, b) => a + b);
          return AlertDialog(
            title: Text(weights ? '决策权重' : '置信度阈值'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final key in values.keys) ...[
                    Text('${names[key]}  ${values[key]}%'),
                    Slider(
                      min: 0,
                      max: 100,
                      divisions: 100,
                      value: values[key]!.toDouble(),
                      onChanged: (v) =>
                          setDialogState(() => values[key] = v.round()),
                    ),
                  ],
                  if (weights) Text('合计 $sum%（需为 100%）'),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('取消'),
              ),
              TextButton(
                onPressed: weights && sum != 100
                    ? null
                    : () => Navigator.pop(context, values),
                child: const Text('保存'),
              ),
            ],
          );
        },
      ),
    );
    if (result != null) await filter.update(result);
  }

  Future<void> _export() async {
    setState(() => exporting = true);
    try {
      await ReplyFeedback.exportToFile();
    } catch (e) {
      SmartDialog.showToast('导出失败：$e');
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = filter.model;
    return Scaffold(
      appBar: AppBar(title: const Text('ai评论过滤')),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: filter,
          builder: (context, _) {
            final cfg = filter.config;
            return ListView(
              children: [
                SwitchListTile(
                  title: const Text('启用 AI 评论过滤'),
                  subtitle: Text(
                    ReplyFilter.supported
                        ? '在本机识别并隐藏达到阈值的评论'
                        : '当前设备架构缺少推理库，可手动标记评论',
                  ),
                  value: filter.enabled,
                  onChanged: ReplyFilter.supported
                      ? (v) => filter.update({'enabled': v})
                      : null,
                ),
                ListTile(
                  title: const Text('置信度阈值'),
                  trailing: Text('${cfg['threshold']}%'),
                  onTap: () => _edit(false),
                ),
                ListTile(
                  title: const Text('决策权重'),
                  subtitle: Text(
                    '正文 ${cfg['text']}% · 用户名 ${cfg['username']}% · 头像 ${cfg['image']}%',
                  ),
                  onTap: () => _edit(true),
                ),
                ExpansionTile(
                  title: const Text('模型下载管理'),
                  initiallyExpanded: true,
                  children: [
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
                            onPressed:
                                !ReplyFilter.supported || progress != null
                                ? null
                                : () async {
                                    try {
                                      if (installed) {
                                        await model.remove();
                                      } else {
                                        await model.download();
                                      }
                                    } catch (e) {
                                      SmartDialog.showToast('模型管理失败：$e');
                                    }
                                  },
                          ),
                        );
                      },
                    ),
                  ],
                ),
                ExpansionTile(
                  title: const Text('其他配置'),
                  children: [
                    SwitchListTile(
                      title: const Text('记录 AI 处理日志'),
                      subtitle: const Text('保留本次运行最近 100 条推理结果'),
                      value: cfg['logging'] as bool,
                      onChanged: (v) => filter.update({'logging': v}),
                    ),
                  ],
                ),
                ExpansionTile(
                  title: const Text('高级配置'),
                  children: [
                    SwitchListTile(
                      title: const Text('按可用模型重新分配权重'),
                      subtitle: const Text(
                        '正文和用户名命中时计满该项权重，头像按概率计分。默认缺失项计零；开启后按有效权重合计折算。',
                      ),
                      value: cfg['normalize'] as bool,
                      onChanged: (v) => filter.update({'normalize': v}),
                    ),
                  ],
                ),
                ListTile(
                  title: const Text('AI 处理日志'),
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
              itemBuilder: (context, i) {
                final entry = logs[i];
                final score = (entry['score'] as num?)?.toStringAsFixed(1);
                return ExpansionTile(
                  title: Text(
                    '评论 ${entry['rpid']} · ${entry['filtered'] == true ? '已过滤' : '已保留'}',
                  ),
                  subtitle: Text(
                    '${entry['time']} · ${score == null ? '无有效决策' : '$score 分'}',
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: SelectableText(
                        const JsonEncoder.withIndent('  ').convert(entry),
                      ),
                    ),
                  ],
                );
              },
            ),
    ),
  );
}
