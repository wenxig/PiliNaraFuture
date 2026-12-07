import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/services/ai_reply/feedback.dart';
import 'package:pilinarafuture/services/ai_reply/filter.dart';

class AiReplyFilter extends StatelessWidget {
  const AiReplyFilter({super.key, required this.sample, required this.child});
  final ReplySample sample;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final filter = ReplyFilter.instance;
    return ListenableBuilder(
      listenable: filter,
      builder: (context, _) {
        final enabled = filter.enabled;
        final decision = enabled ? filter.evaluate(sample) : null;
        final content = _SampleScope(
          sample: sample,
          decision: decision,
          child: child,
        );
        if (decision == null) return content;
        return FutureBuilder<Json>(
          key: ObjectKey(decision),
          future: decision,
          builder: (context, result) {
            if (result.connectionState != ConnectionState.done) {
              return const SizedBox(height: 40);
            }
            return result.data?['filtered'] == true
                ? const SizedBox.shrink()
                : content;
          },
        );
      },
    );
  }
}

class _SampleScope extends InheritedWidget {
  const _SampleScope({
    required this.sample,
    required this.decision,
    required super.child,
  });
  final ReplySample sample;
  final Future<Json>? decision;
  @override
  bool updateShouldNotify(_SampleScope oldWidget) =>
      sample != oldWidget.sample || decision != oldWidget.decision;
}

class MarkAiReply extends StatelessWidget {
  const MarkAiReply({super.key});
  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SampleScope>()!;
    return IconButton(
      tooltip: '标记为 AI 评论',
      visualDensity: VisualDensity.compact,
      iconSize: 17,
      icon: const Icon(Icons.smart_toy_outlined),
      onPressed: () async {
        try {
          await ReplyFeedback.mark(
            scope.sample,
            scope.decision ??
                ReplyFilter.instance.evaluate(scope.sample, manual: true),
          );
          SmartDialog.showToast('已保存到本地改进记录');
        } catch (e) {
          SmartDialog.showToast('记录保存失败：$e');
        }
      },
    );
  }
}
