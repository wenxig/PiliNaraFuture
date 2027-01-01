import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/view_insets.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/reviews/data/source.dart';
import 'package:pilinarafuture/features/reviews/presentation/stars.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/state/signals.dart';

Future<bool> editReview(
  BuildContext context, {
  required String name,
  required int mediaId,
  int? reviewId,
  int? stars,
  String? content,
  ReviewSource? source,
}) async {
  final session = source ?? MediaReviews();
  final saved = await showAppSheet<bool>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    builder: (_) => _ReviewEditor(
      name: name,
      mediaId: mediaId,
      reviewId: reviewId,
      score: stars,
      content: content,
      source: session,
    ),
  );
  return saved == true;
}

class _ReviewEditor extends StatefulWidget {
  const _ReviewEditor({
    required this.source,
    required this.name,
    required this.mediaId,
    this.reviewId,
    this.score,
    this.content,
  });

  final String name;
  final int mediaId;
  final ReviewSource source;
  // modify
  final int? reviewId;
  final int? score;
  final String? content;

  @override
  State<_ReviewEditor> createState() => _ReviewEditorState();
}

class _ReviewEditorState extends State<_ReviewEditor> {
  late final TextEditingController _controller;
  late final Signal<int> _score = signal((widget.score ?? 0).clamp(0, 5));
  late final Signal<bool> _shareFeed = signal(false);
  final _saving = signal(false);
  late final _isMod = widget.reviewId != null;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.content);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  final _preview = Signal<int?>(null);
  void _onScore(int stars) {
    if (_saving.peek()) return;
    _score.value = stars;
  }

  @override
  Widget build(BuildContext context) => SignalBuilder(
    builder: (_) =>
        AbsorbPointer(absorbing: _saving.value, child: _form(context)),
  );

  Widget _form(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 45,
          child: AppBar(
            backgroundColor: Colors.transparent,
            automaticallyImplyLeading: false,
            titleSpacing: 16,
            toolbarHeight: 45,
            title: Text(widget.name),
            actions: [
              IconButton(
                icon: const Icon(Icons.clear, size: 20),
                onPressed: () => dismissRoute(context),
              ),
              const SizedBox(width: 2),
            ],
            shape: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outline.withValues(alpha: 0.1),
              ),
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 8),
            child: SignalBuilder(
              builder: (_) => ReviewStars(
                stars: _preview.value ?? _score.value,
                onChanged: _onScore,
                onPreview: (value) => _preview.value = value,
              ),
            ),
          ),
        ),
        Center(
          child: SignalBuilder(
            builder: (_) {
              final score = _preview.value ?? _score.value;
              return Text(
                switch (score) {
                  1 => tr('pages.pgc_review.post.view.text_00856ed4'),
                  2 => tr('pages.pgc_review.post.view.text_895dcef3'),
                  3 => tr('pages.pgc_review.post.view.text_a3d27cb3'),
                  4 => tr('pages.pgc_review.post.view.text_38e5b024'),
                  5 => tr('pages.pgc_review.post.view.text_2ea731cc'),
                  _ => tr('pages.pgc_review.post.view.text_8ab77ce4'),
                },
                style: TextStyle(
                  fontSize: 16,
                  color: score == 0
                      ? theme.colorScheme.outline
                      : const Color(0xFFFFAD35),
                ),
              );
            },
          ),
        ),
        Flexible(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              maxLength: 100,
              minLines: 5,
              maxLines: 5,
              controller: _controller,
              decoration: const InputDecoration(border: OutlineInputBorder()),
              textInputAction: TextInputAction.done,
            ),
          ),
        ),
        if (!_isMod)
          Padding(
            padding: const EdgeInsets.only(left: 12, right: 12, bottom: 12),
            child: PressTarget(
              behavior: .opaque,
              onTap: _shareFeed.invert,
              child: SignalBuilder(
                builder: (_) {
                  final shareFeed = _shareFeed.value;
                  Color color = shareFeed
                      ? theme.colorScheme.primary
                      : theme.colorScheme.outline;
                  return Row(
                    mainAxisSize: .min,
                    children: [
                      Icon(
                        size: 22,
                        shareFeed
                            ? Icons.check_box_outlined
                            : Icons.check_box_outline_blank_outlined,
                        color: color,
                      ),
                      Text(
                        tr('pages.pgc_review.post.view.text_7d9a3ea0'),
                        style: TextStyle(color: color),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ViewInsetsSafeArea(
          child: Container(
            padding: EdgeInsets.only(
              left: 12,
              right: 12,
              top: 6,
              bottom: MediaQuery.paddingOf(context).bottom + 6,
            ),
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.colorScheme.onInverseSurface,
              border: Border(
                top: BorderSide(
                  width: 0.5,
                  color: theme.colorScheme.outline.withValues(alpha: 0.1),
                ),
              ),
            ),
            child: SignalBuilder(
              builder: (_) => FilledButton.tonal(
                style: FilledButton.styleFrom(
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  padding: EdgeInsets.zero,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.all(Radius.circular(6)),
                  ),
                ),
                onPressed: !_saving.value && _score.value > 0 ? _onPost : null,
                child: _isMod
                    ? Text(tr('pages.pgc_review.post.view.text_05183656'))
                    : Text(tr('pages.pgc_review.post.view.text_b61f333b')),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _onPost() async {
    if (_saving.peek() ||
        _score.peek() == 0 ||
        ModalRoute.isCurrentOf(context) != true) {
      return;
    }
    if (!widget.source.current || !activeAccounts.main.isLogin) {
      SmartDialog.showToast(
        tr('pages.pgc_review.post.view.showtoast_14a2c5dc'),
      );
      return;
    }
    final draft = ShortReview(
      mediaId: widget.mediaId,
      reviewId: widget.reviewId,
      stars: _score.peek(),
      content: _controller.text,
      shareFeed: _shareFeed.peek(),
    );
    _saving.value = true;
    try {
      final result = await widget.source.save(draft);
      if (!mounted || !widget.source.current) return;
      if (result.isSuccess) {
        finishRoute(context, true);
        SmartDialog.showToast(
          _isMod
              ? tr('pages.pgc_review.post.view.showtoast_42195ba2')
              : tr('pages.pgc_review.post.view.showtoast_5538c20e'),
        );
      } else {
        result.toast();
      }
    } finally {
      if (mounted) _saving.value = false;
    }
  }
}
