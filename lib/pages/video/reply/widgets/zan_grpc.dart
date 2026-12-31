import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/http/reply.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:fixnum/fixnum.dart' as $fixnum;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

class ZanButtonGrpc extends StatelessWidget {
  const ZanButtonGrpc({
    super.key,
    required this.replyItem,
    this.preview = false,
  });

  final ReplyInfo replyItem;
  final bool preview;

  Future<void> onHateReply(
    BuildContext context, {
    required bool isLike,
    required bool isDislike,
  }) async {
    feedBack();
    final int oid = replyItem.oid.toInt();
    final int rpid = replyItem.id.toInt();
    final int action = isDislike ? 0 : 1;
    final res = await ReplyHttp.hateReply(
      type: replyItem.type.toInt(),
      action: action,
      oid: oid,
      rpid: rpid,
    );
    // SmartDialog.dismiss();
    if (res.isSuccess) {
      SmartDialog.showToast(
        isDislike
            ? tr('pages.video.reply.widgets.zan_grpc.showtoast_65096626')
            : tr('pages.video.reply.widgets.zan_grpc.showtoast_9ebeb188'),
      );
      if (isDislike) {
        replyItem.replyControl.action = $fixnum.Int64.ZERO;
      } else {
        if (isLike) replyItem.like -= $fixnum.Int64.ONE;
        replyItem.replyControl.action = $fixnum.Int64.TWO;
      }
      if (context.mounted) {
        (context as Element).markNeedsBuild();
      }
    } else {
      res.toast();
    }
  }

  // 评论点赞
  Future<void> onLikeReply(
    BuildContext context, {
    required bool isLike,
    required bool isDislike,
  }) async {
    feedBack();
    final int oid = replyItem.oid.toInt();
    final int rpid = replyItem.id.toInt();
    // 1 已点赞 2 不喜欢 0 未操作
    final int action = isLike ? 0 : 1;
    final res = await ReplyHttp.likeReply(
      type: replyItem.type.toInt(),
      oid: oid,
      rpid: rpid,
      action: action,
    );
    if (res.isSuccess) {
      SmartDialog.showToast(
        isLike
            ? tr('pages.video.reply.widgets.zan_grpc.showtoast_341f41d6')
            : tr('pages.video.reply.widgets.zan_grpc.showtoast_1b3f994b'),
      );
      if (isLike) {
        replyItem
          ..like -= $fixnum.Int64.ONE
          ..replyControl.action = $fixnum.Int64.ZERO;
      } else {
        replyItem
          ..like += $fixnum.Int64.ONE
          ..replyControl.action = $fixnum.Int64.ONE;
      }
      if (context.mounted) {
        (context as Element).markNeedsBuild();
      }
    } else {
      res.toast();
    }
  }

  static void _toastNotLogin() {
    SmartDialog.showToast(
      tr('pages.video.reply.widgets.zan_grpc.showtoast_14a2c5dc'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLogin = activeAccounts.main.isLogin;
    final ThemeData theme = Theme.of(context);
    late bool isProcessing = false;
    final action = replyItem.replyControl.action;
    final isLike = action == $fixnum.Int64.ONE;
    final isDislike = action == $fixnum.Int64.TWO;
    final outline = theme.colorScheme.onSurfaceVariant;
    final primary = theme.colorScheme.primary;
    final ButtonStyle style = TextButton.styleFrom(
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.compact,
    );
    Future<void> wrapProcessing(
      Future<void> Function(
        BuildContext context, {
        required bool isLike,
        required bool isDislike,
      })
      action,
    ) async {
      if (isProcessing) return;
      isProcessing = true;
      try {
        await action(context, isLike: isLike, isDislike: isDislike);
      } finally {
        isProcessing = false;
      }
    }

    final dislikeBtn = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 36),
      child: TextButton(
        style: const ButtonStyle(
          visualDensity: .compact,
          tapTargetSize: .shrinkWrap,
          padding: WidgetStatePropertyAll(.zero),
          minimumSize: WidgetStatePropertyAll(.square(40)),
        ),
        onPressed: isLogin ? () => wrapProcessing(onHateReply) : _toastNotLogin,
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
    final likeCount = Text(
      preview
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
        onPressed: isLogin ? () => wrapProcessing(onLikeReply) : _toastNotLogin,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 4,
          children: [if (preview) likeCount, likeIcon, if (!preview) likeCount],
        ),
      ),
    );
    if (preview) return likeBtn;
    final swap = Pref.swapReplyLikeDislike;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [swap ? likeBtn : dislikeBtn, swap ? dislikeBtn : likeBtn],
    );
  }
}
