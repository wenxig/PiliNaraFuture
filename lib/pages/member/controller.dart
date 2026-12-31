import 'dart:math';

import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart'
    show ExtendedNestedScrollViewState;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/features/people/presentation/remarks.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/http/video.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/member/tab_type.dart';
import 'package:pilinarafuture/models/model_owner.dart';
import 'package:pilinarafuture/models_new/space/space/data.dart';
import 'package:pilinarafuture/models_new/space/space/elec.dart';
import 'package:pilinarafuture/models_new/space/space/live.dart';
import 'package:pilinarafuture/models_new/space/space/reservation_card_list.dart';
import 'package:pilinarafuture/models_new/space/space/setting.dart';
import 'package:pilinarafuture/models_new/space/space/tab2.dart';
import 'package:pilinarafuture/pages/common/common_data_controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/nested_scroll_ext.dart';
import 'package:pilinarafuture/utils/request_utils.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class MemberController extends CommonDataController<SpaceData, SpaceData?>
    with GetTickerProviderStateMixin {
  MemberController({required this.mid, this.fromViewAid});
  int mid;
  String? username;
  String? userAvatar;

  late final account = activeAccounts.main;

  Signal<String> remark = signal('');

  Live? live;
  int? silence;

  int? isFollowed; // 被关注
  Signal<int> relation = signal(0);
  bool get isFollow {
    final relation = this.relation.value;
    return relation != 0 && relation != 128 && relation != -1;
  }

  SpaceSetting? spaceSetting;
  List<SpaceTab2>? tab2;
  late List<Tab> tabs;
  TabController? tabController;
  Signal<int> contributeInitialIndex = signal(0);

  bool? hasSeasonOrSeries;

  List<ElecItem>? charges;
  int? chargeCount;
  bool get hasCharge => chargeCount != null && chargeCount! > 0;

  int? medal;
  List<Owner>? guards;
  Object? guardCount;
  bool get hasGuard => guards?.isNotEmpty ?? false;

  List<ReservationCardItem>? reserves;

  final String? fromViewAid;

  final scrollKey = GlobalKey<ExtendedNestedScrollViewState>();

  @override
  void onInit() {
    super.onInit();
    queryData();
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<SpaceData> response) {
    final data = response.response;
    final card = data.card;
    username = card?.name ?? '';
    userAvatar = card?.face;

    isFollowed = card?.relation?.isFollowed;

    // charge
    final elec = data.elec;
    charges = elec?.list;
    chargeCount = elec?.total;
    // guard
    final guard = data.guard;
    guards = guard?.item;
    guardCount = guard?.count;
    // medal
    medal = data.medal;

    reserves = data.reservationCardList;

    switch (data.relation) {
      case -1:
        relation.value = 128;
      case -999:
        if (data.guestRelation == -1) {
          relation.value = -1;
        }
      default:
        relation.value = card?.relation?.isFollow == 1
            ? data.relSpecial == 1
                  ? -10
                  : card?.relation?.status ?? 2
            : data.relation ?? 0;
    }
    tab2 = data.tab2;
    live = data.live;
    silence = card?.silence;
    if ((data.ugcSeason?.count != null && data.ugcSeason?.count != 0) ||
        data.series?.item?.isNotEmpty == true) {
      hasSeasonOrSeries = true;
    }
    final showMemberShop = Pref.showMemberShop;
    tab2?.retainWhere(
      (item) =>
          MemberTabType.contains(item.param!, showMemberShop: showMemberShop),
    );
    if (tab2?.isNotEmpty == true) {
      if (data.hasItem != true && tab2!.first.param == 'home') {
        // remove empty home tab
        tab2!.removeAt(0);
      }
      if (tab2!.isNotEmpty) {
        int initialIndex = -1;
        MemberTabType memberTab = Pref.memberTab;
        if (memberTab != MemberTabType.def) {
          initialIndex = tab2!.indexWhere((item) {
            return item.param == memberTab.name;
          });
        }
        if (initialIndex == -1) {
          if (data.defaultTab == 'video') {
            data.defaultTab = 'contribute';
          }
          initialIndex = tab2!.indexWhere((item) {
            return item.param == data.defaultTab;
          });
        }
        tabs = tab2!
            .map(
              (item) => Tab(
                child: Text(item.title ?? '', softWrap: false, overflow: .fade),
              ),
            )
            .toList();
        tabController?.dispose();
        tabController = TabController(
          vsync: this,
          length: tabs.length,
          initialIndex: max(0, initialIndex),
        );
      }
    }
    if (mid == account.mid) {
      spaceSetting = data.setting;
    }
    remark.value = people.remarks[mid] ?? '';
    loadingState.value = response;
    return true;
  }

  @override
  bool handleError(String? errMsg) {
    tab2 = [
      SpaceTab2(
        title: tr('pages.member.controller.title_780353e5'),
        param: 'dynamic',
      ),
      SpaceTab2(
        title: tr('pages.member.controller.title_d627c377'),
        param: 'contribute',
        items: [
          SpaceTab2Item(
            title: tr('pages.member.controller.title_c20f7618'),
            param: 'video',
          ),
        ],
      ),
      SpaceTab2(
        title: tr('pages.member.controller.title_60a53514'),
        param: 'favorite',
      ),
      SpaceTab2(
        title: tr('pages.member.controller.title_0cf49169'),
        param: 'bangumi',
      ),
    ];
    tabs = tab2!.map((item) => Tab(text: item.title)).toList();
    tabController?.dispose();
    tabController = TabController(vsync: this, length: tabs.length);
    username = errMsg;
    loadingState.value = const Success(null);
    return true;
  }

  @override
  Future<LoadingState<SpaceData>> customGetData() =>
      MemberHttp.space(mid: mid, fromViewAid: fromViewAid);

  void editRemark(BuildContext context) {
    final textController = TextEditingController(text: remark.value);
    showDialog(
      context: context,
      builder: (context) {
        final theme = Theme.of(context);
        return AlertDialog(
          title: Text(tr('pages.member.controller.text_4e02726a')),
          content: TextField(
            controller: textController,
            minLines: 1,
            maxLines: 3,
            autofocus: true,
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              hintText: tr('pages.member.controller.hinttext_53832250'),
              hintStyle: TextStyle(
                fontSize: 14,
                color: theme.colorScheme.outline,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => finishRoute(context),
              child: Text(
                tr('pages.member.controller.text_2cd0f3be'),
                style: TextStyle(color: theme.colorScheme.outline),
              ),
            ),
            TextButton(
              onPressed: () {
                final newRemark = textController.text.trim();
                people.setRemark(mid, newRemark);
                remark.value = newRemark;
                refreshRemarks();
                finishRoute(context);
              },
              child: Text(tr('pages.member.controller.text_fac2a67a')),
            ),
          ],
        );
      },
    ).whenComplete(textController.dispose);
  }

  void blockUser(BuildContext context) {
    if (!account.isLogin) {
      people.block(mid);
      SmartDialog.showToast(tr('pages.member.controller.showtoast_e04041df'));
      return;
    }
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(tr('pages.member.controller.text_f56c6c82')),
        content: Text(
          relation.value != 128
              ? tr('pages.member.controller.text_4e90b656')
              : tr('pages.member.controller.text_4996610f'),
        ),
        actions: [
          TextButton(
            onPressed: () {
              finishRoute(context);
              people.block(mid);
            },
            child: Text(tr('pages.member.controller.text_384a3e67')),
          ),
          TextButton(
            onPressed: () => finishRoute(context),
            child: Text(
              tr('pages.member.controller.text_2cd0f3be'),
              style: TextStyle(color: Theme.of(context).colorScheme.outline),
            ),
          ),
          TextButton(
            onPressed: () {
              finishRoute(context);
              _onBlock();
            },
            child: Text(tr('pages.member.controller.text_36f33ada')),
          ),
        ],
      ),
    );
  }

  void shareUser() {
    ShareUtils.shareText('https://space.bilibili.com/$mid');
  }

  Future<void> _onBlock() async {
    final isBlocked = relation.value == 128;
    final res = await VideoHttp.relationMod(
      mid: mid,
      act: isBlocked ? 6 : 5,
      reSrc: 11,
    );
    if (res.isSuccess) {
      relation.value = isBlocked ? 0 : 128;
    }
  }

  void onFollow(BuildContext context) {
    if (mid == account.mid) {
      nav.open(RouteId.editProfile);
    } else if (relation.value == 128) {
      _onBlock();
    } else {
      if (!account.isLogin) {
        SmartDialog.showToast(tr('pages.member.controller.showtoast_14a2c5dc'));
        return;
      }
      RequestUtils.actionRelationMod(
        context: context,
        mid: mid,
        isFollow: isFollow,
        afterMod: (attribute) => relation.value = attribute,
      );
    }
  }

  @override
  void onClose() {
    tabController?.dispose();
    super.onClose();
  }

  Future<void> onRemoveFan() async {
    final res = await VideoHttp.relationMod(mid: mid, act: 7, reSrc: 11);
    if (res.isSuccess) {
      isFollowed = null;
      if (relation.value == 4) {
        relation.value = 2;
      }
      SmartDialog.showToast(tr('pages.member.controller.showtoast_1ca489cc'));
    } else {
      res.toast();
    }
  }

  void onTapTab(int value) {
    if (tabController?.indexIsChanging == false) {
      scrollKey.currentState?.animToTop();
    }
  }

  Future<void> vipExpAdd() async {
    final res = await UserHttp.vipExpAdd();
    if (res.isSuccess) {
      SmartDialog.showToast(tr('pages.member.controller.showtoast_097c4d58'));
    } else {
      res.toast();
    }
  }
}
