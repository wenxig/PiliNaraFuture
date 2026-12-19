import 'package:pilinarafuture/i18n/reply_strings.dart';
import 'package:pilinarafuture/i18n/strings.dart';

import 'dart:async';

import 'package:flutter/rendering.dart' show RenderAbstractViewport;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/services/ai_reply/feedback.dart';
import 'package:pilinarafuture/services/ai_reply/filter.dart';

class AiReplyFilter extends StatefulWidget {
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
  State<AiReplyFilter> createState() => _AiReplyFilterState();
}

class _AiReplyFilterState extends State<AiReplyFilter> {
  final filter = ReplyFilter.instance;
  ReplyReview? _review;
  bool _active = true;

  bool _visible() {
    if (!_active || !mounted) return false;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return false;
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return true;
    final offset = box.localToGlobal(Offset.zero, ancestor: viewport);
    return viewport.paintBounds.overlaps(offset & box.size);
  }

  @override
  void deactivate() {
    _active = false;
    super.deactivate();
  }

  @override
  void activate() {
    super.activate();
    _active = true;
  }

  @override
  void dispose() {
    if (_review case final previous?) filter.release(previous, _visible);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: filter,
    builder: (context, _) {
      final sample = widget.sample;
      final previous = _review;
      // Kept-alive routes and tabs can remain mounted after the user leaves.
      if (!TickerMode.valuesOf(context).enabled) {
        if (previous != null) filter.release(previous, _visible);
        _review = null;
        return widget.child;
      }
      final review = filter.watch(sample, _visible, intro: widget.intro);
      if (previous != null && previous != review) {
        filter.release(previous, _visible);
      }
      _review = review;
      return ReplyFilterTransition(
        key: ValueKey((sample.oid, sample.id)),
        decision: review.decision,
        acquitted: filter.isAcquitted((sample.oid, sample.id)),
        child: _SampleScope(
          sample: sample,
          acquitted: filter.isAcquitted((sample.oid, sample.id)),
          review:
              filter.textEnabled && !filter.isAcquitted((sample.oid, sample.id))
              ? review
              : null,
          child: widget.child,
        ),
      );
    },
  );
}

class ReplyFilterTransition extends StatelessWidget {
  const ReplyFilterTransition({
    super.key,
    required this.decision,
    this.acquitted = false,
    required this.child,
  });

  final Future<Json> decision;
  final bool acquitted;
  final Widget child;

  @override
  Widget build(BuildContext context) => FutureBuilder<Json>(
    future: decision,
    builder: (context, result) {
      final hidden =
          result.connectionState == ConnectionState.done &&
          result.data?['filtered'] == true &&
          !(acquitted && result.data?['origin'] == 'ai');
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
    required this.acquitted,
    required this.review,
    required super.child,
  });
  final ReplySample sample;
  final bool acquitted;
  final ReplyReview? review;
  @override
  bool updateShouldNotify(_SampleScope oldWidget) =>
      sample != oldWidget.sample ||
      review != oldWidget.review ||
      acquitted != oldWidget.acquitted;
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
    if (scope == null || scope.review == null) return;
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
      await ReplyFeedback.mark(scope.sample, scope.review!.keep());
      if (!context.mounted || key != _sampleKey) return;
      setState(() => _marked = true);
      final messenger = ScaffoldMessenger.maybeOf(context);
      if (messenger != null) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(tr('common.widgets.ai_reply_filter.text_5f656071')),
          ),
        );
      } else {
        SmartDialog.showToast(
          tr('common.widgets.ai_reply_filter.showtoast_5f656071'),
        );
      }
    } catch (error) {
      SmartDialog.showToast(
        tr('common.widgets.ai_reply_filter.showtoast_38c094f4', [error]),
      );
    } finally {
      if (mounted && key == _sampleKey) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<_SampleScope>();
    if (scope?.acquitted == true) {
      return Text(
        tr('common.widgets.ai_reply_filter.text_13322403'),
        style: Theme.of(context).textTheme.labelSmall,
      );
    }
    if (scope == null || scope.review == null) {
      return const SizedBox.shrink();
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: _marked == true
              ? tr('common.widgets.ai_reply_filter.tooltip_b28d44e5')
              : tr('common.widgets.ai_reply_filter.tooltip_a5481bf4'),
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
        _RateLabel(key: ObjectKey(scope.review), review: scope.review!),
      ],
    );
  }
}

class _RateLabel extends StatelessWidget {
  const _RateLabel({super.key, required this.review});
  final ReplyReview review;

  static String _percent(Object? score) =>
      score is num && score.isFinite ? '${score.toStringAsFixed(1)}%' : '—';

  static String _detail(Json progress, String stage) {
    final decision = progress['decisions']?[stage];
    if (progress['error'] == true || decision?['error'] != null)
      return tr('common.widgets.ai_reply_filter.detail_78fc411a');
    if (decision == null)
      return tr('common.widgets.ai_reply_filter.detail_26c8cfcb');
    if (decision['skipped'] case final String reason)
      return replyReason(reason);
    if (stage == 'username') {
      return switch (decision['label']) {
        'avatar_match' => tr('common.widgets.ai_reply_filter.detail_fd047ccb'),
        'control' => tr('common.widgets.ai_reply_filter.detail_1c6022b7'),
        _ => tr('common.widgets.ai_reply_filter.detail_3389d3c0'),
      };
    }
    return _percent(decision['confidence']);
  }

  @override
  Widget build(BuildContext context) => MenuAnchor(
    menuChildren: [
      ValueListenableBuilder<Json>(
        valueListenable: review.progress,
        builder: (context, progress, _) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: SizedBox(
            width: 204,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (stage, title) in const [
                  ('text', 'reply.stage.text'),
                  ('username', 'reply.stage.username'),
                  ('image', 'reply.stage.image'),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        Text(
                          tr(title),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            _detail(progress, stage),
                            textAlign: TextAlign.end,
                            style: Theme.of(context).textTheme.labelLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ],
    builder: (context, controller, child) => Tooltip(
      message: tr('common.widgets.ai_reply_filter.message_44c081da'),
      child: InkWell(
        onTap: () => controller.isOpen ? controller.close() : controller.open(),
        borderRadius: BorderRadius.circular(6),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
          child: child,
        ),
      ),
    ),
    child: ValueListenableBuilder<Json>(
      valueListenable: review.progress,
      builder: (context, progress, _) {
        final percentage = _percent(progress['confidence']);
        final retained = progress['retained'] == true;
        return Text(
          retained
              ? tr('common.widgets.ai_reply_filter.text_4d61c470', [percentage])
              : percentage,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w300,
            fontStyle: retained ? FontStyle.italic : FontStyle.normal,
            color: ColorScheme.of(context).onSurfaceVariant
                .withValues(alpha: 0.6),
          ),
        );
      },
    ),
  );
}
