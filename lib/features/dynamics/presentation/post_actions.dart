import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/features/dynamics/application/feed_session.dart';
import 'package:pilinarafuture/features/dynamics/application/post_statistics.dart';
import 'package:pilinarafuture/features/interactions/presentation/count_button.dart';
import 'package:pilinarafuture/features/interactions/presentation/item_action_builder.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/utils/feed_back.dart';

final _posts = PostStatistics();

class PostLikeButton extends StatelessWidget {
  const PostLikeButton({super.key, required this.id, required this.stat});
  final Object? id;
  final DynamicStat? stat;

  @override
  Widget build(BuildContext context) {
    final key = postId(id);
    final like = stat;
    Widget button(VoidCallback? onPressed) => CountButton(
      icon: FontAwesomeIcons.thumbsUp,
      activeIcon: FontAwesomeIcons.solidThumbsUp,
      label: tr('pages.dynamics.widgets.action_panel.text_aced5d7f'),
      activeLabel: tr('interaction.liked'),
      count: like?.count,
      active: like?.status ?? false,
      onPressed: onPressed,
    );
    if (key == null || like == null) return button(null);
    return ItemActionBuilder(
      actions: _posts.likes,
      id: key,
      model: like,
      builder: (_, action) => button(() {
        final next = like.status != true;
        action.run<void>(
          send: () {
            feedBack();
            return DynamicsHttp.thumbDynamic(dynamicId: key, up: next ? 1 : 2);
          },
          apply: (item, _) => PostStatistics.setLiked(item, next),
          feedback: (result) {
            if (result.isSuccess) {
              SmartDialog.showToast(
                tr(
                  next
                      ? 'utils.request_utils.showtoast_1b3f994b'
                      : 'utils.request_utils.showtoast_341f41d6',
                ),
              );
            } else {
              result.toast();
            }
          },
        );
      }),
    );
  }
}

class RepostButton extends StatelessWidget {
  const RepostButton({
    super.key,
    required this.id,
    required this.stat,
    required this.editor,
    this.onMissing,
  });

  final Object? id;
  final DynamicStat? stat;
  final Widget Function(VoidCallback success) editor;
  final VoidCallback? onMissing;

  @override
  Widget build(BuildContext context) {
    final key = postId(id);
    final forward = stat;
    Widget button(VoidCallback? onPressed) => CountButton(
      icon: FontAwesomeIcons.shareFromSquare,
      label: tr('pages.dynamics.widgets.action_panel.text_02107ba3'),
      count: forward?.count,
      onPressed: onPressed,
    );
    if (key == null) return button(onMissing);
    void open(VoidCallback success) {
      showAppSheet<void>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        enableDrag: false,
        builder: (_) => editor(success),
      );
    }

    if (forward == null) return button(() => open(() {}));
    return ItemActionBuilder(
      actions: _posts.reposts,
      id: key,
      model: forward,
      builder: (_, action) => button(() {
        if (action.current) open(() => action.confirm(PostStatistics.reposted));
      }),
    );
  }
}
