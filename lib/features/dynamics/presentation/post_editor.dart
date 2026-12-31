import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/application/submission.dart';
import 'package:pilinarafuture/features/dynamics/data/feed_session.dart';
import 'package:pilinarafuture/features/dynamics/data/post_request.dart';
import 'package:pilinarafuture/features/dynamics/domain/post_payload.dart';
import 'package:pilinarafuture/features/dynamics/presentation/visibility.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/publish/common_rich_text_pub_page.dart';

abstract class PostEditor<W extends CommonRichTextPubPage>
    extends CommonRichTextPubPageState<W> {
  Widget withProgress(Widget child) => SignalBuilder(
    builder: (_) {
      final busy = submitting;
      return Stack(
        fit: StackFit.passthrough,
        children: [
          AbsorbPointer(absorbing: busy, child: child),
          if (busy)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(
                semanticsLabel: tr('pages.dynamics_create.view.msg_34a13c0e'),
              ),
            ),
        ],
      );
    },
  );

  Future<void> publishPost(
    PostPayload post, {
    required String success,
    required String message,
    VoidCallback? onSuccess,
    Future<LoadingState<void>> Function()? comment,
  }) async {
    final feed = activeFeed;
    final navigator = Navigator.of(context);
    final result = await submitPost(
      current: () => feed.current,
      send: () => sendPost(post),
      comment: comment,
    );
    if (result case Success(:final response)) {
      if (mounted) hasPub = true;
      if (!feed.current) return;
      if (!post.editing) feed.published(response.id);
      if (post.checkVisibility) {
        checkPostVisibility(navigator, id: response.id, message: message);
      }
      if (!mounted) return;
      finishRoute(context);
      final problem = response.commentFailure;
      SmartDialog.showToast(
        problem == null
            ? success
            : problem.toString().isEmpty
            ? tr('publish.commentFailed')
            : tr('pages.dynamics_repost.view.showtoast_abb749d1', [problem]),
      );
      onSuccess?.call();
    } else if (mounted && feed.current) {
      result.toast();
    }
  }
}
