import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/filtered_replies.dart';
import 'package:pilinarafuture/services/ai_reply/filter.dart';

enum _LogStatus {
  all('全部'),
  filtered('已过滤'),
  kept('已保留'),
  acquitted('错误屏蔽');

  const _LogStatus(this.label);
  final String label;
}

class AiReplyLogPage extends StatefulWidget {
  const AiReplyLogPage({super.key});

  @override
  State<AiReplyLogPage> createState() => _AiReplyLogPageState();
}

class _AiReplyLogPageState extends State<AiReplyLogPage> {
  final filter = ReplyFilter.instance;
  _LogStatus _status = _LogStatus.all;

  static Json _comment(Json entry) =>
      (entry['comment'] as Map?)?.cast<String, dynamic>() ?? const {};

  _LogStatus _getStatus(Json entry) {
    if (filter.isAcquitted(ReplyFilter.commentKey(_comment(entry)))) {
      return _LogStatus.acquitted;
    }
    return entry['filtered'] == true ? _LogStatus.filtered : _LogStatus.kept;
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('AI 处理日志')),
    body: Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
          child: Row(
            spacing: 6,
            children: [
              for (final status in _LogStatus.values)
                ChoiceChip(
                  label: Text(status.label),
                  selected: status == _status,
                  onSelected: (_) => setState(() => _status = status),
                ),
            ],
          ),
        ),
        Expanded(
          child: ValueListenableBuilder<List<Json>>(
            valueListenable: filter.logs,
            builder: (context, all, _) {
              final logs = _status == _LogStatus.all
                  ? all
                  : all.where((entry) => _getStatus(entry) == _status).toList();
              if (logs.isEmpty) {
                return Center(
                  child: Text(all.isEmpty ? '暂无处理日志' : '没有符合条件的日志'),
                );
              }
              return ListView.builder(
                itemCount: logs.length,
                itemBuilder: (context, index) {
                  final entry = logs[index];
                  final comment = _comment(entry);
                  final text = comment['text']?.toString() ?? '';
                  final username = comment['username']?.toString() ?? '';
                  final confidence = (entry['confidence'] as num?)
                      ?.toStringAsFixed(1);
                  final decisions = entry['decisions'] is Map
                      ? Map<String, dynamic>.from(entry['decisions'] as Map)
                      : <String, dynamic>{};
                  return Card(
                    key: ObjectKey(entry),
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
                            '评论 ${entry['rpid']} · ${_getStatus(entry).label}',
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
                          AcquitReplyButton(comment: comment, decision: entry),
                          const SizedBox(height: 10),
                          SelectableText(
                            const JsonEncoder.withIndent('  ')
                                .convert(decisions),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
