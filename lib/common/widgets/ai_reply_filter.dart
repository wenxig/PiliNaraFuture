import 'dart:async';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/services/ai_reply/feedback.dart';
import 'package:pilinarafuture/services/ai_reply/filter.dart';

class AiReplyFilter extends StatelessWidget {
  const AiReplyFilter({
    super.key,
    required this.sample,
    required this.child,
    this.intro,
  });
  final String? intro;
  final ReplySample sample;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final filter = ReplyFilter.instance;
    return ListenableBuilder(
      listenable: filter,
      builder: (context, _) {
        final enabled = filter.enabled;
        final preset = filter.config['preset'] as String;
        final stages = preset == '自定义'
            ? filter.config['customRules'] as List
            : ReplyFilter.presets[preset]!['rules'] as List;
        final decision = filter.evaluate(sample, intro: intro);
        final content = _SampleScope(
          sample: sample,
          decision: enabled && stages.contains('text') ? decision : null,
          child: child,
        );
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

class MarkAiReply extends StatefulWidget {
  const MarkAiReply({super.key});

  @override
  State<MarkAiReply> createState() => _MarkAiReplyState();
}

class _MarkAiReplyState extends State<MarkAiReply> {
  (String, String)? _sampleKey;
  bool? _marked;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = context.dependOnInheritedWidgetOfExactType<_SampleScope>();
    if (scope == null || scope.decision == null) return;
    final key = (scope.sample.oid, scope.sample.id);
    if (key == _sampleKey) return;
    _sampleKey = key;
    _marked = null;
    _saving = false;
    unawaited(_loadMarked(scope.sample, key));
  }

  Future<void> _loadMarked(ReplySample sample, (String, String) key) async {
    try {
      final marked = await ReplyFeedback.isMarked(sample);
      if (mounted && _sampleKey == key) setState(() => _marked = marked);
    } catch (_) {
      if (mounted && _sampleKey == key) setState(() => _marked = false);
    }
  }

  Future<void> _mark(BuildContext context, _SampleScope scope) async {
    final key = _sampleKey;
    setState(() => _saving = true);
    try {
      await ReplyFeedback.mark(
        scope.sample,
        scope.decision!,
      );
      if (!context.mounted || key != _sampleKey) return;
      setState(() => _marked = true);
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger != null) {
        messenger.showSnackBar(
          const SnackBar(content: Text('已保存到本地改进记录')),
        );
      } else {
        SmartDialog.showToast('已保存到本地改进记录');
      }
    } catch (error) {
      SmartDialog.showToast('记录保存失败：$error');
    } finally {
      if (mounted && key == _sampleKey) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SampleScope>();
    if (scope == null || scope.decision == null) {
      return const SizedBox.shrink();
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: _marked == true ? '已标记为 AI 评论' : '标记为 AI 评论',
          visualDensity: VisualDensity.compact,
          iconSize: 17,
          icon: _saving
              ? const SizedBox.square(
                  dimension: 17,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Icon(
                  _marked == true ? Icons.smart_toy : Icons.smart_toy_outlined,
                  color: _marked == true
                      ? ColorScheme.of(context).primary
                      : null,
                ),
          onPressed: _saving || _marked != false
              ? null
              : () => _mark(context, scope),
        ),
        FutureBuilder<Json>(
          future: scope.decision,
          builder: (context, result) {
            final confidence = result.connectionState == ConnectionState.done
                ? (result.data?['confidence'])
                : null;
            final percentage = confidence is num && confidence.isFinite
                ? '${confidence.toStringAsFixed(1)}%'
                : '—';
            return Text(
              'AI率 $percentage',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w300,
                color: ColorScheme.of(context).onSurfaceVariant.withValues(
                  alpha: 0.6,
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
