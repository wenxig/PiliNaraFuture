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
        return ReplyFilterTransition(
          key: ValueKey((sample.oid, sample.id)),
          decision: decision,
          child: content,
        );
      },
    );
  }
}

class ReplyFilterTransition extends StatelessWidget {
  const ReplyFilterTransition({
    super.key,
    required this.decision,
    required this.child,
  });

  final Future<Json> decision;
  final Widget child;

  @override
  Widget build(BuildContext context) => FutureBuilder<Json>(
    future: decision,
    builder: (context, result) {
      final hidden =
          result.connectionState == ConnectionState.done &&
          result.data?['filtered'] == true;
      return TweenAnimationBuilder<double>(
        tween: Tween(end: hidden ? 0.0 : 1.0),
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 260),
        curve: Curves.easeInOut,
        child: SizedBox(width: double.infinity, child: child),
        builder: (context, visible, child) {
          if (visible == 0) return const SizedBox.shrink();
          return IgnorePointer(
            ignoring: hidden,
            child: ClipRect(
              child: Align(
                alignment: Alignment.topCenter,
                heightFactor: visible,
                child: FractionalTranslation(
                  translation: Offset(visible - 1, 0),
                  child: child,
                ),
              ),
            ),
          );
        },
      );
    },
  );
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
