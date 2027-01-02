import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/pages/dynamics_repost/view.dart';
import 'package:pilinarafuture/pages/share/view.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/utils/video_utils.dart';

void showVideoShareDialog(
  BuildContext context, {
  required String bvid,
  required bool isLogin,
  required int aid,
  required String title,
  required VideoDetailData? detail,
  required int? cid,
  required Duration? position,
  VoidCallback? onShared,
  VoidCallback? onOpenDetail,
}) {
  final partIndex = detail?.pages?.indexWhere((e) => e.cid == cid);
  final addIndex = partIndex != null && partIndex > 0;
  final playedTimePos = VideoUtils.playedTimePos(position, addIndex);
  final author = detail?.owner?.name;
  final canRepost = isLogin && detail != null;
  final videoUrl =
      '${HttpString.baseUrl}/video/$bvid/${addIndex ? '?p=${partIndex + 1}' : ''}';
  showAppDialog<void>(
    context: context,
    builder: (dialogContext) => SimpleDialog(
      clipBehavior: Clip.hardEdge,
      contentPadding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        ListTile(
          dense: true,
          title: Text(
            tr('pages.video.introduction.ugc.controller.text_8e86f9b1'),
            style: const TextStyle(fontSize: 14),
          ),
          onTap: () {
            dismissRoute(dialogContext);
            Utils.copyText(videoUrl);
            onShared?.call();
          },
          trailing: playedTimePos.isNotEmpty
              ? iconButton(
                  tooltip: tr(
                    'pages.video.introduction.ugc.controller.tooltip_b898f5e9',
                  ),
                  icon: const Icon(Icons.timer_outlined),
                  onPressed: () {
                    dismissRoute(dialogContext);
                    Utils.copyText('$videoUrl$playedTimePos');
                    onShared?.call();
                  },
                )
              : null,
        ),
        ListTile(
          dense: true,
          title: Text(
            tr('pages.video.introduction.ugc.controller.text_be06288e'),
            style: const TextStyle(fontSize: 14),
          ),
          onTap: () {
            dismissRoute(dialogContext);
            PiliAndroidHelper.openUrl(videoUrl);
          },
        ),
        ListTile(
          dense: true,
          title: Text(
            tr('pages.video.introduction.ugc.controller.text_1a24caba'),
            style: const TextStyle(fontSize: 14),
          ),
          onTap: () {
            dismissRoute(dialogContext);
            ShareUtils.shareText(
              author == null || author.isEmpty
                  ? '$title $videoUrl'
                  : '$title UP主: $author - $videoUrl',
            );
            onShared?.call();
          },
        ),
        if (onOpenDetail != null)
          ListTile(
            dense: true,
            title: Text(
              tr('pages.shorts.item.text_0d95c517'),
              style: const TextStyle(fontSize: 14),
            ),
            onTap: () {
              dismissRoute(dialogContext);
              onOpenDetail();
            },
          ),
        if (canRepost)
          ListTile(
            dense: true,
            title: Text(
              tr('pages.video.introduction.ugc.controller.text_d8216c17'),
              style: const TextStyle(fontSize: 14),
            ),
            onTap: () {
              dismissRoute(dialogContext);
              showAppSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                enableDrag: false,
                builder: (context) => RepostPanel(
                  rid: aid,
                  dynType: 8,
                  pic: detail.pic,
                  title: title,
                  uname: detail.owner?.name,
                  replyInfo: (
                    oid: aid,
                    replyType: VideoType.ugc.replyType,
                  ),
                  mentionItem: detail.owner?.mentionItem,
                ),
              );
            },
          ),
        if (canRepost &&
            detail.pic != null &&
            author != null &&
            detail.owner?.mid != null)
          ListTile(
            dense: true,
            title: Text(
              tr('pages.video.introduction.ugc.controller.text_49a4223a'),
              style: const TextStyle(fontSize: 14),
            ),
            onTap: () {
              dismissRoute(dialogContext);
              try {
                showPrivateShare(
                  context,
                  content: {
                    "id": aid.toString(),
                    "title": title,
                    "headline": title,
                    "source": 5,
                    "thumb": detail.pic!,
                    "author": author,
                    "author_id": detail.owner!.mid!.toString(),
                  },
                );
              } catch (e) {
                SmartDialog.showToast(e.toString());
              }
            },
          ),
      ],
    ),
  );
}
