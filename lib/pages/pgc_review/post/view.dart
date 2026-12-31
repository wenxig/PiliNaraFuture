import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/common/widgets/view_insets_safe_area.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/pgc.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/state/signals.dart';

class PgcReviewPostPanel extends StatefulWidget {
  const PgcReviewPostPanel({
    super.key,
    required this.name,
    required this.mediaId,
    this.reviewId,
    this.score,
    this.content,
  });

  final String name;
  final dynamic mediaId;
  // modify
  final dynamic reviewId;
  final int? score;
  final String? content;

  @override
  State<PgcReviewPostPanel> createState() => _PgcReviewPostPanelState();
}

class _PgcReviewPostPanelState extends State<PgcReviewPostPanel> {
  late final TextEditingController _controller;
  late final Signal<int> _score = signal((widget.score ?? 0));
  late final Signal<bool> _shareFeed = signal(false);
  late final Signal<bool> _enablePost = signal(_isMod);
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
    _enablePost.value = true;
    _score.value = stars;
  }

  @override
  Widget build(BuildContext context) {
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
                onPressed: Get.back,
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
            child: Listener(
              onPointerCancel: (_) => _preview.value = null,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onHorizontalDragUpdate: (details) => _preview.value =
                    (details.localPosition.dx ~/ 50).clamp(0, 4) + 1,
                onHorizontalDragCancel: () => _preview.value = null,
                onHorizontalDragEnd: (_) {
                  final stars = _preview.value;
                  _preview.value = null;
                  if (stars != null) _onScore(stars);
                },
                onTapUp: (details) =>
                    _onScore((details.localPosition.dx ~/ 50).clamp(0, 4) + 1),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (index) {
                    return SignalBuilder(
                      builder: (_) => index < (_preview.value ?? _score.value)
                          ? const Icon(
                              CustomIcons.star_favorite_solid,
                              size: 50,
                              color: Color(0xFFFFAD35),
                            )
                          : const Icon(
                              CustomIcons.star_favorite_line,
                              size: 50,
                              color: Colors.grey,
                            ),
                    );
                  }),
                ),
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
            child: GestureDetector(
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
                onPressed: _enablePost.value ? _onPost : null,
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
    if (_isMod) {
      final res = await PgcHttp.pgcReviewMod(
        mediaId: widget.mediaId,
        score: _score.value * 2,
        content: _controller.text,
        reviewId: widget.reviewId,
      );
      if (res.isSuccess) {
        Get.back();
        SmartDialog.showToast(
          tr('pages.pgc_review.post.view.showtoast_42195ba2'),
        );
      } else {
        res.toast();
      }
      return;
    }
    if (!activeAccounts.main.isLogin) {
      SmartDialog.showToast(
        tr('pages.pgc_review.post.view.showtoast_14a2c5dc'),
      );
      return;
    }
    final res = await PgcHttp.pgcReviewPost(
      mediaId: widget.mediaId,
      score: _score.value * 2,
      content: _controller.text,
      shareFeed: _isMod ? false : _shareFeed.value,
    );
    if (res.isSuccess) {
      Get.back();
      SmartDialog.showToast(
        tr('pages.pgc_review.post.view.showtoast_5538c20e'),
      );
    } else {
      res.toast();
    }
  }
}
