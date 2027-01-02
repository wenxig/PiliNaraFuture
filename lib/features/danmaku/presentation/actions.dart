import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/common/widgets/dialog/report.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/danmaku/application/reactions.dart';
import 'package:pilinarafuture/features/danmaku/data/rules.dart';
import 'package:pilinarafuture/http/danmaku.dart';
import 'package:pilinarafuture/http/danmaku_block.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/i18n/strings.dart';

abstract final class DanmakuActions {
  static int? get _viewer =>
      activeAccounts.main.isLogin ? activeAccounts.revision : null;
  static bool _canAct(VideoDanmaku item) {
    if (_viewer == item.account) return true;
    SmartDialog.showToast(
      _viewer == null
          ? tr('pages.video.widgets.header_control.showtoast_48144f96')
          : tr('danmaku.action.changed'),
    );
    return false;
  }

  static final _reactions = DanmakuReactions(
    account: () => _viewer,
    like: DanmakuHttp.danmakuLike,
    recall: DanmakuHttp.danmakuRecall,
    feedback: (result, liked) {
      if (!result.isSuccess) {
        if (result case Failure(kind: FailureKind.network, errMsg: null)) {
          SmartDialog.showToast(tr('http.response.unknown'));
        } else {
          result.toast();
        }
        return;
      }
      SmartDialog.showToast(switch (liked) {
        true => tr('action.liked'),
        false => tr('action.unliked'),
        null => tr('pages.video.widgets.header_control.showtoast_5223f91b'),
      });
    },
  );
  static Future<void> toggle(VideoDanmaku item) async {
    if (_canAct(item)) await _reactions.toggle(item);
  }

  static Future<void> recall(
    DanmakuItem<DanmakuExtra> item,
    VideoDanmaku extra,
  ) async {
    if (_canAct(extra) &&
        await _reactions.remove(extra) &&
        identical(item.content.extra, extra)) {
      item.expired = true;
    }
  }

  static Future<void> report(
    BuildContext context, {
    required VideoDanmaku extra,
  }) {
    if (_canAct(extra)) {
      final cid = extra.cid;
      final revision = activeAccounts.revision;
      return autoWrapReportDialog(
        context,
        blockLocally: extra.mid.isEmpty
            ? null
            : () => danmakuRules.blockLocal(extra.mid),
        blockLabel: tr('danmaku.block.sender'),
        ReportOptions.danmakuReport,
        withContent: ReportOptions.danmakuReportCheck,
        contentRequired: ReportOptions.danmakuReportCheck,
        (reasonType, reasonDesc, banUid) async {
          if (banUid && extra.mid.isNotEmpty) {
            final added = await DanmakuFilterHttp.danmakuFilterAdd(
              filter: extra.mid,
              type: 2,
            );
            if (revision != activeAccounts.revision) {
              return const Failure(null, kind: FailureKind.cancelled);
            }
            if (added.isSuccess) {
              await saveLocalChange(() => danmakuRules.addSynced(extra.mid));
            } else {
              added.toast();
            }
            if (revision != activeAccounts.revision) {
              return const Failure(null, kind: FailureKind.cancelled);
            }
          }
          return DanmakuHttp.danmakuReport(
            reason: reasonType,
            cid: cid,
            id: extra.id,
            content: reasonDesc,
          );
        },
      );
    }
    return Future.value();
  }

  static Future<void> reportLive(
    BuildContext context, {
    required int roomId,
    required String msg,
    required LiveDanmaku extra,
  }) {
    if (activeAccounts.main.isLogin) {
      return autoWrapReportDialog(
        context,
        ReportOptions.liveDanmakuReport,
        withContent: ReportOptions.liveDanmakuReportCheck,
        contentRequired: ReportOptions.liveDanmakuReportCheck,
        (reasonType, reasonDesc, banUid) {
          return LiveHttp.liveDmReport(
            roomId: roomId,
            mid: extra.mid,
            msg: msg,
            reason: ReportOptions.liveDanmakuReport['']![reasonType]!,
            reasonId: reasonType,
            dmType: extra.dmType,
            idStr: extra.id,
            ts: extra.ts,
            sign: extra.ct,
          );
        },
      );
    } else {
      return SmartDialog.showToast(
        tr('pages.video.widgets.header_control.showtoast_48144f96'),
      );
    }
  }
}
