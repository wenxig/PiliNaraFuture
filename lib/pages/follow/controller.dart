import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/follow_order_type.dart';
import 'package:pilinarafuture/models/member/tags.dart';
import 'package:pilinarafuture/pages/follow/child/child_controller.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class FollowController extends GetxController with GetTickerProviderStateMixin {
  final String tag;
  FollowController(this.tag, this.userId, this.userName);
  final int? userId;
  final String? userName;

  late final int mid;
  late final Signal<String?> name;
  late final bool isOwner;

  late final Signal<LoadingState> followState = signal(LoadingState.loading());
  late final ListSignal<MemberTagItemModel> tabs = ListSignal(
    <MemberTagItemModel>[],
  );
  TabController? tabController;

  late final Signal<FollowOrderType> orderType = signal(Pref.followOrderType);

  void toggleOrderType() {
    final FollowOrderType type = orderType.value == .def ? .attention : .def;
    orderType.value = type;
    for (var e in tabs) {
      try {
        Get.find<FollowChildController>(tag: '$tag${e.tagid}').onReload();
      } catch (_) {}
    }
    prefs.write(K.followOrderType.to(type.index));
  }

  @override
  void onInit() {
    super.onInit();
    final ownerMid = activeAccounts.main.mid;
    final int? mid = userId;
    this.mid = mid ?? ownerMid;
    isOwner = ownerMid == this.mid;
    if (isOwner) {
      queryFollowUpTags();
    } else {
      final String? name = userName;
      this.name = Signal<String?>(name);
      if (name == null) {
        _queryUserName();
      }
    }
  }

  Future<void> _queryUserName() async {
    final res = await MemberHttp.memberCardInfo(mid: mid);
    name.value = res.dataOrNull?.card?.name;
  }

  Future<void> queryFollowUpTags() async {
    final res = await MemberHttp.followUpTags();
    if (res case Success(:final response)) {
      tabs.value = [MemberTagItemModel(name: '全部关注'), ...response];
      onInitTab();
      followState.value = Success(tabs.hashCode);
    } else {
      followState.value = res;
    }
  }

  void onInitTab() {
    int initialIndex = 0;
    if (tabController != null) {
      initialIndex = tabController!.index.clamp(0, tabs.length - 1);
      tabController!.dispose();
    }
    tabController = TabController(
      initialIndex: initialIndex,
      length: tabs.length,
      vsync: this,
    );
  }

  void onCreateFavTag(({int tagid, String tagName}) res) {
    if (isClosed) return;
    if (followState.value.isSuccess) {
      tabs.add(MemberTagItemModel.fromCreate(res));
      onInitTab();
      followState.notifyMutation();
    } else {
      followState.value = LoadingState.loading();
      queryFollowUpTags();
    }
  }

  Future<void> onUpdateTag(MemberTagItemModel item, String tagName) async {
    final res = await MemberHttp.updateFollowTag(item.tagid!, tagName);
    if (res.isSuccess) {
      item.name = tagName;
      tabs.notifyMutation();
      SmartDialog.showToast(tr('pages.follow.controller.showtoast_3602152b'));
    } else {
      res.toast();
    }
  }

  Future<void> onDelTag(int index, int tagid) async {
    final res = await MemberHttp.delFollowTag(tagid);
    if (res.isSuccess) {
      tabs.removeAt(index);
      onInitTab();
      followState.notifyMutation();
      SmartDialog.showToast(tr('pages.follow.controller.showtoast_5223f91b'));
    } else {
      res.toast();
    }
  }

  @override
  void onClose() {
    tabController?.dispose();
    tabController = null;
    super.onClose();
  }
}
