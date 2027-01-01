import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/count.dart';
import 'package:pilinarafuture/features/interactions/application/item_actions.dart';
import 'package:pilinarafuture/features/interactions/presentation/item_action_builder.dart';
import 'package:pilinarafuture/features/replies/application/reactions.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/http/reply.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

final _replies = ItemActions<ReplyTarget, ReplyInfo>();

class ZanButtonGrpc extends StatelessWidget {
  const ZanButtonGrpc({
    super.key,
    required this.replyItem,
    this.preview = false,
  });

  final ReplyInfo replyItem;
  final bool preview;

  void _react(ItemAction<ReplyTarget, ReplyInfo> action, ReplyReaction button) {
    if (!action.loggedIn) {
      SmartDialog.showToast(
        tr('pages.video.reply.widgets.zan_grpc.showtoast_14a2c5dc'),
      );
      return;
    }
    final next = action.model.reaction.toggle(button);
    final target = action.id;
    action.run<void>(
      send: () {
        feedBack();
        return ReplyHttp.reactToReply(
          positive: button == .like,
          type: target.type.toInt(),
          oid: target.oid.toInt(),
          rpid: target.id.toInt(),
          enabled: next != .neutral,
        );
      },
      apply: (row, _) => row.setReaction(next),
      feedback: (result) {
        if (!result.isSuccess) {
          result.toast();
          return;
        }
        SmartDialog.showToast(
          tr(switch (next) {
            .like => 'pages.video.reply.widgets.zan_grpc.showtoast_1b3f994b',
            .dislike => 'pages.video.reply.widgets.zan_grpc.showtoast_9ebeb188',
            .neutral when button == .like =>
              'pages.video.reply.widgets.zan_grpc.showtoast_341f41d6',
            .neutral => 'pages.video.reply.widgets.zan_grpc.showtoast_65096626',
          }),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) => ItemActionBuilder(
    actions: _replies,
    id: replyItem.target,
    model: replyItem,
    builder: _buttons,
  );

  Widget _buttons(
    BuildContext context,
    ItemAction<ReplyTarget, ReplyInfo> action,
  ) {
    final theme = Theme.of(context);
    final reaction = replyItem.reaction;
    final isLike = reaction == .like;
    final isDislike = reaction == .dislike;
    final outline = theme.colorScheme.onSurfaceVariant;
    final primary = theme.colorScheme.primary;
    final ButtonStyle style = TextButton.styleFrom(
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
    final dislikeBtn = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 36),
      child: TextButton(
        style: const ButtonStyle(
          visualDensity: .compact,
          tapTargetSize: .shrinkWrap,
          padding: WidgetStatePropertyAll(.zero),
          minimumSize: WidgetStatePropertyAll(.square(40)),
        ),
        onPressed: () => _react(action, .dislike),
        child: Icon(
          isDislike
              ? FontAwesomeIcons.solidThumbsDown
              : FontAwesomeIcons.thumbsDown,
          size: 16,
          color: isDislike ? primary : outline,
          semanticLabel: isDislike
              ? tr('pages.video.reply.widgets.zan_grpc.semanticlabel_bc3af2de')
              : tr('pages.video.reply.widgets.zan_grpc.semanticlabel_85b73b13'),
        ),
      ),
    );
    final likeIcon = Icon(
      isLike ? FontAwesomeIcons.solidThumbsUp : FontAwesomeIcons.thumbsUp,
      size: 16,
      color: isLike ? primary : outline,
      semanticLabel: isLike
          ? tr('pages.video.reply.widgets.zan_grpc.semanticlabel_6c1fdbbf')
          : tr('pages.video.reply.widgets.zan_grpc.semanticlabel_aced5d7f'),
    );
    final likeCount = CountTransition(
      value: replyItem.like.toInt(),
      label: preview
          ? '${replyItem.like}'
          : NumUtils.numFormat(replyItem.like.toInt()),
      style: TextStyle(
        color: isLike ? primary : outline,
        fontSize: theme.textTheme.labelSmall!.fontSize,
      ),
    );
    final likeBtn = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 36),
      child: TextButton(
        style: style,
        onPressed: () => _react(action, .like),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [if (preview) likeCount, likeIcon, if (!preview) likeCount],
        ),
      ),
    );
    if (preview) return likeBtn;
    final swap = prefs.read(K.swapReplyLikeDislike);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [swap ? likeBtn : dislikeBtn, swap ? dislikeBtn : likeBtn],
    );
  }
}
