import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart'
    show RefreshIndicatorState;
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/loading_state.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/models/common/later_view_type.dart';
import 'package:pilinarafuture/models/common/mine_tab_type.dart';
import 'package:pilinarafuture/models/common/theme/theme_type.dart';
import 'package:pilinarafuture/models/user/info.dart';
import 'package:pilinarafuture/models/user/stat.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';
import 'package:pilinarafuture/models_new/history/data.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/models_new/later/data.dart';
import 'package:pilinarafuture/models_new/later/list.dart';
import 'package:pilinarafuture/models_new/sub/sub/data.dart';
import 'package:pilinarafuture/models_new/sub/sub/list.dart';
import 'package:pilinarafuture/pages/common/common_controller.dart'
    show ScrollOrRefreshMixin;
import 'package:pilinarafuture/pages/common/common_list_controller.dart';
import 'package:pilinarafuture/services/account_service.dart';
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/storage.dart';
import 'package:pilinarafuture/utils/storage_key.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/theme_utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart' hide RefreshIndicatorState;

class MineController extends GetxController
    with AccountMixin, ScrollOrRefreshMixin {
  @override
  AccountService accountService = Get.find<AccountService>();

  @override
  final ScrollController scrollController = ScrollController();

  @override
  final GlobalKey<RefreshIndicatorState> refreshKey =
      GlobalKey<RefreshIndicatorState>();

  @override
  Future<void> showRefresh() => refreshKey.currentState?.show() ?? onRefresh();

  @override
  void onClose() {
    scrollController.dispose();
    super.onClose();
  }

  // 用户信息 头像、昵称、lv
  Rx<UserInfoData> get userInfo => accountService.userInfo;
  // 用户状态 动态、关注、粉丝
  final Rx<UserStat> userStat = const UserStat().obs;

  final Rx<ThemeType> themeType = Pref.themeType.obs;

  ThemeType get nextThemeType =>
      ThemeType.values[(themeType.value.index + 1) % ThemeType.values.length];

  static RxBool anonymity =
      (Accounts.account.isNotEmpty && !Accounts.heartbeat.isLogin).obs;

  late final list = <({IconData icon, String title, VoidCallback onTap})>[
    (
      icon: CustomIcons.folderDownloadOutline,
      title: tr('pages.mine.controller.title_ed068529'),
      onTap: () => nav.open(RouteId.download),
    ),
    (
      icon: Icons.subtitles_outlined,
      title: tr('pages.mine.controller.title_a08d53b5'),
      onTap: () => nav.open(RouteId.danmakuArchive),
    ),
    (
      icon: CustomIcons.history,
      title: tr('pages.mine.controller.title_4f7668cd'),
      onTap: () {
        if (isLogin) {
          nav.open(RouteId.history);
        }
      },
    ),
    (
      icon: CustomIcons.subscriptions_outlined,
      title: tr('pages.mine.controller.title_79aad303'),
      onTap: () {
        if (isLogin) {
          nav.open(RouteId.subscription);
        }
      },
    ),
    (
      icon: CustomIcons.watch_later_outlined,
      title: tr('pages.mine.controller.title_5d2cb017'),
      onTap: () {
        if (isLogin) {
          nav.open(RouteId.later);
        }
      },
    ),
  ];

  late final Set<MineTabType> mineTabs;
  FavCtr? favCtr;
  HistoryCtr? historyCtr;
  LaterCtr? laterCtr;
  SubCtr? subCtr;

  Iterable<MineRefreshMixin> tabCtr() sync* {
    if (favCtr != null) yield favCtr!;
    if (historyCtr != null) yield historyCtr!;
    if (laterCtr != null) yield laterCtr!;
    if (subCtr != null) yield subCtr!;
  }

  void _initTabs() {
    mineTabs = Pref.mineTabs;
    for (final tab in mineTabs) {
      switch (tab) {
        case .favorite:
          favCtr = FavCtr();
        case .history:
          historyCtr = HistoryCtr();
        case .later:
          laterCtr = LaterCtr();
        case .sub:
          subCtr = SubCtr();
      }
    }
  }

  @override
  void onInit() {
    super.onInit();
    _initTabs();
    if (isLogin) {
      accountService.refreshProfile();
      queryUserStatOwner();
      tabCtr().forEach((ctr) => ctr.queryData());
    }
  }

  bool get isLogin => accountService.isLogin.value;

  Future<void> queryUserStatOwner() async {
    final main = Accounts.main;
    final res = await UserHttp.userStatOwner();
    if (!identical(main, Accounts.main)) return;
    if (res case Success(:final response)) {
      userStat.value = response;
    }
  }

  static void onChangeAnonymity() {
    if (Accounts.account.isEmpty) {
      SmartDialog.showToast(tr('pages.mine.controller.showtoast_48144f96'));
      return;
    }
    final newVal = !anonymity.value;
    anonymity.value = newVal;
    if (newVal) {
      SmartDialog.dismiss();
      SmartDialog.show<bool>(
        clickMaskDismiss: false,
        usePenetrate: true,
        displayTime: const Duration(seconds: 2),
        alignment: Alignment.bottomCenter,
        builder: (context) {
          final theme = Theme.of(context);
          final style = TextStyle(
            color: theme.colorScheme.onSecondaryContainer,
          );
          return ColoredBox(
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: EdgeInsets.only(
                top: 15,
                left: 20,
                right: 20,
                bottom: MediaQuery.viewPaddingOf(context).bottom + 15,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      const Icon(MdiIcons.incognito, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        tr('pages.mine.controller.text_33dd27ca'),
                        style: theme.textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    tr('pages.mine.controller.text_813b593e'),
                    style: theme.textTheme.bodySmall,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        onPressed: () {
                          SmartDialog.dismiss(result: true);
                          SmartDialog.showToast(
                            tr('pages.mine.controller.showtoast_ba82fb00'),
                          );
                        },
                        child: Text(
                          tr('pages.mine.controller.text_7d8c1e23'),
                          style: style,
                        ),
                      ),
                      const SizedBox(width: 10),
                      TextButton(
                        onPressed: () {
                          SmartDialog.dismiss();
                          SmartDialog.showToast(
                            tr('pages.mine.controller.showtoast_c3e4da50'),
                          );
                        },
                        child: Text(
                          tr('pages.mine.controller.text_e2a3539c'),
                          style: style,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ).then((res) {
        if (res == false) {
          return;
        }
        res == true
            ? Accounts.set(AccountType.heartbeat, AnonymousAccount())
            : Accounts.accountMode[AccountType.heartbeat.index] =
                  AnonymousAccount();
      });
    } else {
      Accounts.set(AccountType.heartbeat, Accounts.main);
      SmartDialog.dismiss(result: false);
      SmartDialog.show(
        clickMaskDismiss: false,
        usePenetrate: true,
        displayTime: const Duration(seconds: 1),
        alignment: Alignment.bottomCenter,
        builder: (context) {
          final theme = Theme.of(context);
          return ColoredBox(
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: EdgeInsets.only(
                top: 15,
                left: 20,
                right: 20,
                bottom: MediaQuery.viewPaddingOf(context).bottom + 15,
              ),
              child: Row(
                children: [
                  const Icon(MdiIcons.incognitoOff, size: 20),
                  const SizedBox(width: 10),
                  Text(
                    tr('pages.mine.controller.text_27ee00c6'),
                    style: theme.textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          );
        },
      );
    }
  }

  void onChangeTheme() {
    final newVal = nextThemeType;
    themeType.value = newVal;
    GStorage.setting.put(SettingBoxKey.themeMode, newVal.index);
    Get.changeThemeMode(ThemeUtils.themeMode = newVal.toThemeMode);
  }

  void push(String name) {
    late final mid = userInfo.value.mid;
    if (isLogin && mid != null) {
      nav.open(RouteId.values.byName(name), parameters: {'mid': '$mid'});
    }
  }

  void onLogin([bool longPress = false]) {
    if (!accountService.isLogin.value || longPress) {
      nav.open(RouteId.loginPage);
    } else {
      nav.space(userInfo.value.mid);
    }
  }

  @override
  Future<void> onRefresh({bool isManual = true}) {
    if (!accountService.isLogin.value) {
      return Future.syncValue(null);
    }
    return Future.wait([
      if (isManual) accountService.refreshProfile(),
      queryUserStatOwner(),
      ...tabCtr().map((ctr) => ctr.onRefresh(isManual: isManual)),
    ]);
  }

  @override
  void onChangeAccount(bool isLogin) {
    userStat.value = const UserStat();
    if (isLogin) {
      onRefresh(isManual: false);
    } else {
      tabCtr().forEach(
        (ctr) => ctr.loadingState.value = LoadingState.loading(),
      );
    }
  }
}

const _ps = 20;

mixin MineRefreshMixin<R, T> on CommonListController<R, T> {
  int? count;

  @override
  void checkIsEnd(int length) {
    if (count != null && length >= count!) {
      isEnd = true;
    }
  }

  @override
  Future<void> onRefresh({bool isManual = true}) {
    count = null;
    if (isManual) {
      return super.onRefresh().whenComplete(scrollController.jumpToTop);
    }
    return super.onRefresh();
  }
}

class FavCtr extends CommonListController<FavFolderData, FavFolderInfo>
    with MineRefreshMixin {
  @override
  List<FavFolderInfo>? getDataList(FavFolderData response) {
    count = response.count;
    if (response.hasMore == false) isEnd = true;
    return response.list;
  }

  @override
  Future<LoadingState<FavFolderData>> customGetData() =>
      FavHttp.userfavFolder(pn: page, ps: _ps, mid: Accounts.main.mid);
}

class HistoryCtr extends CommonListController<HistoryData, HistoryItemModel>
    with MineRefreshMixin {
  int? viewAt;
  int? max;

  @override
  List<HistoryItemModel>? getDataList(HistoryData response) {
    final last = response.list?.lastOrNull;
    if (last == null) {
      isEnd = true;
      max = viewAt = null;
    } else {
      isEnd = false;
      max = last.history.oid;
      viewAt = last.viewAt;
    }
    return response.list;
  }

  @override
  Future<LoadingState<HistoryData>> customGetData() => UserHttp.historyList(
    type: 'all',
    viewAt: viewAt,
    max: max,
    ps: _ps,
    account: Accounts.history,
  );

  @override
  Future<void> onRefresh({bool isManual = true}) {
    viewAt = null;
    max = null;
    return super.onRefresh(isManual: isManual);
  }
}

class LaterCtr extends CommonListController<LaterData, LaterItemModel>
    with MineRefreshMixin {
  @override
  List<LaterItemModel>? getDataList(LaterData response) {
    count = response.count;
    return response.list;
  }

  @override
  Future<LoadingState<LaterData>> customGetData() =>
      UserHttp.seeYouLater(page: page, ps: _ps, viewed: LaterViewType.all.type);
}

class SubCtr extends CommonListController<SubData, SubItemModel>
    with MineRefreshMixin {
  @override
  List<SubItemModel>? getDataList(SubData response) {
    count = response.count;
    if (response.hasMore == false) isEnd = true;
    return response.list;
  }

  @override
  Future<LoadingState<SubData>> customGetData() =>
      UserHttp.userSubFolder(pn: page, ps: _ps, mid: Accounts.main.mid);
}
