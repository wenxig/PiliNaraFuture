import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/video/video_ai_conclusion/model_result.dart';

// ai总结
Future<AiConclusionResult?> loadVideoSummary(
  String bvid,
  int cid,
  int? mid, {
  required bool Function() active,
}) async {
  final revision = activeAccounts.revision;
  if (!activeAccounts.heartbeat.isLogin) {
    SmartDialog.showToast(
      tr('pages.video.introduction.ugc.controller.showtoast_14a2c5dc'),
    );
    return null;
  }
  SmartDialog.showLoading<void>(
    msg: tr('pages.video.introduction.ugc.controller.msg_fd0fd438'),
  );
  final res = await VideoHttp.aiConclusion(
    bvid: bvid,
    cid: cid,
    upMid: mid,
  ).whenComplete(() => SmartDialog.dismiss<void>(status: SmartStatus.loading));
  if (!active() || activeAccounts.revision != revision) return null;
  if (res case Success(:final response)) {
    return response.modelResult;
  } else if (res is Failure && res.code == 1) {
    SmartDialog.showToast(
      tr('pages.video.introduction.ugc.controller.showtoast_641c03af'),
    );
  } else {
    SmartDialog.showToast(
      tr('pages.video.introduction.ugc.controller.showtoast_29ec0194'),
    );
  }
  return null;
}
