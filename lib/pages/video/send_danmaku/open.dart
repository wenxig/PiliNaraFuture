import 'package:canvas_danmaku/models/danmaku_content_item.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/publish_route.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/danmaku.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/send_danmaku/view.dart';
import 'package:pilinarafuture/settings/appearance.dart';

extension VideoComposer on VideoDetailController {
  Future<void> showShootDanmakuSheet(BuildContext context) async {
    final player = plPlayerController;
    final actor = activeAccounts.main;
    final id = cid.peek();
    final video = bvid;
    final sameMedia = guardSource();
    bool active() => sameMedia() && identical(actor, activeAccounts.main);
    if (player.dmState.contains(id)) {
      SmartDialog.showToast(tr('pages.video.controller.showtoast_cfc8122c'));
      return;
    }
    final resume = autoPlay && player.playerStatus.isPlaying;
    if (resume) await player.pause();
    try {
      if (!context.mounted || !active()) return;
      final position = player.positionInMilliseconds;
      final child = SendDanmakuPanel(
        initialValue: savedDanmaku,
        onSave: (text) {
          if (active()) savedDanmaku = text;
        },
        dmConfig: dmConfig,
        onSaveDmConfig: (settings) {
          if (active()) dmConfig = settings;
        },
        send: (draft) async {
          if (!active()) {
            return const Failure(null, kind: FailureKind.cancelled);
          }
          final colorful = draft.color == Colors.transparent;
          final reply = await DanmakuHttp.shootDanmaku(
            oid: id,
            bvid: video,
            progress: position,
            msg: draft.text,
            mode: draft.mode,
            fontSize: draft.fontSize,
            color: colorful ? null : draft.color.toARGB32() & 0xffffff,
            colorful: colorful,
          );
          if (!active()) {
            return const Failure(null, kind: FailureKind.cancelled);
          }
          return reply.mapSuccess<void>((receipt) {
            savedDanmaku = null;
            final dmid = receipt.dmid;
            if (dmid != null && dmid > 0) {
              player.segments
                  .submissions(id, create: true)
                  ?.add(
                    player.videoDanmaku(id, dmid, player.midHash),
                    positionMs: position,
                    text: draft.text,
                    mode: draft.mode,
                    fontSize: draft.fontSize,
                    color: colorful
                        ? 0xffffff
                        : draft.color.toARGB32() & 0xffffff,
                    colorful: colorful,
                  );
              player.danmakuClock.refresh(player.positionInMilliseconds);
              return;
            }
            // Without a server ID the receipt cannot be matched to a later
            // segment. Keep the existing one-off echo, without inventing an ID.
            player.danmakuController?.addDanmaku(
              DanmakuContentItem<DanmakuExtra>(
                draft.text,
                color: colorful ? Colors.white : draft.color,
                type: switch (draft.mode) {
                  5 => DanmakuItemType.top,
                  4 => DanmakuItemType.bottom,
                  _ => DanmakuItemType.scroll,
                },
                isSmall: draft.fontSize == smallDanmakuFontSize,
                selfSend: true,
                isColorful: colorful,
              ),
            );
          });
        },
      );
      await Navigator.of(context).push(
        PublishRoute<void>(
          pageBuilder: (_, _, _) => player.darkVideoPage
              ? Theme(data: appTheme.darkTheme, child: child)
              : child,
        ),
      );
    } finally {
      if (resume && sameMedia()) await player.play();
    }
  }
}
