import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/fan.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/follow/data.dart';
import 'package:pilinarafuture/pages/follow_type/controller.dart';
import 'package:pilinarafuture/state/signals.dart';

class FansController extends FollowTypeController {
  FansController(this.showName, this.userId, this.userName);
  final int? userId;
  final String? userName;
  final bool showName;
  late final bool isOwner;

  @override
  void init() {
    final ownerMid = activeAccounts.main.mid;
    final int? mid = userId;
    this.mid = mid ?? ownerMid;
    isOwner = ownerMid == this.mid;
    if (showName && !isOwner) {
      final String? name = userName;
      this.name = Signal<String?>(name);
      if (name == null) {
        queryUserName();
      }
    }
    queryData();
  }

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
