import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/fan.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/follow/data.dart';
import 'package:pilinarafuture/pages/follow_type/controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class FansController extends FollowTypeController {
  FansController(this.showName, super.userId, super.userName);
  final bool showName;

  @override
  bool get loadName => showName && !isOwner;

  @override
  Future<LoadingState<FollowData>> customGetData() =>
      FanHttp.fans(vmid: mid, pn: page, orderType: 'attention');

  Future<void> onRemoveFan(int index, int mid) async {
    final res = await VideoHttp.relationMod(mid: mid, act: 7, reSrc: 11);
    if (res.isSuccess) {
      loadingState
        ..value.data!.removeAt(index)
        ..notifyMutation();
      SmartDialog.showToast(tr('pages.fan.controller.showtoast_1ca489cc'));
    } else {
      res.toast();
    }
  }
}
