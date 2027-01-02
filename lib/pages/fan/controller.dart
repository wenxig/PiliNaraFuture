import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/people/data/relationships.dart';
import 'package:pilinarafuture/http/fan.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/follow/data.dart';
import 'package:pilinarafuture/pages/follow_type/controller.dart';

class FansController extends FollowTypeController {
  FansController(this.showName, super.userId, super.userName);
  final bool showName;

  @override
  bool get loadName => showName && !isOwner;

  @override
  Future<LoadingState<FollowData>> customGetData() =>
      FanHttp.fans(vmid: mid, pn: page, orderType: 'attention');

  final _pending = <int>{};
  Future<void> onRemoveFan(int mid) async {
    if (!isOwner || !current || !_pending.add(mid)) return;
    try {
      final res = await activeRelationships.change(mid, .removeFan);
      if (!current) return;
      if (res.isSuccess) {
        final removed = removeRows((item) => item.mid == mid);
        if (removed > 0 && total.peek() > 0) total.value = total.peek() - 1;
        SmartDialog.showToast(tr('pages.fan.controller.showtoast_1ca489cc'));
      } else {
        res.toast();
      }
    } finally {
      _pending.remove(mid);
    }
  }
}
