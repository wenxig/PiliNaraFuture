import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/presentation/profile_listener.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/later_view_type.dart';
import 'package:pilinarafuture/models/common/mine_tab_type.dart';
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
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/navigation.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

class MineController extends ViewModel
    with ProfileBinding, ScrollOrRefreshMixin, RefreshImplMixin {
  MineController({AccountProfile? profile}) : profile = profile ?? mainProfile;

  @override
  final AccountProfile profile;

  @override
  final ScrollController scrollController = ScrollController();

  int _statsRequest = 0;

  @override
  void release() {
    for (final section in tabCtr()) {
      section.dispose();
    }
    scrollController.dispose();
    super.release();
  }

  // 用户信息 头像、昵称、lv
  ReadonlySignal<UserInfoData> get userInfo => profile.userInfo;
  // 用户状态 动态、关注、粉丝
  final Signal<UserStat> userStat = signal(const UserStat());

  late final list = <({IconData icon, String title, VoidCallback onTap})>[
    (
      icon: CustomIcons.folderDownloadOutline,
      title: tr('pages.mine.controller.title_ed068529'),
      onTap: () => nav.open<void>(RouteId.download),
    ),
    (
      icon: Icons.subtitles_outlined,
      title: tr('pages.mine.controller.title_a08d53b5'),
      onTap: () => nav.open<void>(RouteId.danmakuArchive),
    ),
    (
      icon: CustomIcons.history,
      title: tr('pages.mine.controller.title_4f7668cd'),
      onTap: () {
        if (isLogin) {
          nav.open<void>(RouteId.history);
        }
      },
    ),
    (
      icon: CustomIcons.subscriptions_outlined,
      title: tr('pages.mine.controller.title_79aad303'),
      onTap: () {
        if (isLogin) {
          nav.open<void>(RouteId.subscription);
        }
      },
    ),
    (
      icon: CustomIcons.watch_later_outlined,
      title: tr('pages.mine.controller.title_5d2cb017'),
      onTap: () {
        if (isLogin) {
          nav.open<void>(RouteId.later);
        }
      },
    ),
  ];

  late final Set<MineTabType> mineTabs;
  FavCtr? favCtr;
  HistoryCtr? historyCtr;
  LaterCtr? laterCtr;
  SubCtr? subCtr;

  Iterable<MineRefreshMixin<Object?, Object?>> tabCtr() sync* {
    if (favCtr != null) yield favCtr!;
    if (historyCtr != null) yield historyCtr!;
    if (laterCtr != null) yield laterCtr!;
    if (subCtr != null) yield subCtr!;
  }

  void _initTabs() {
    mineTabs = prefs.mineTabs;
    for (final tab in mineTabs) {
      switch (tab) {
        case .favorite:
          favCtr = FavCtr()..start();
        case .history:
          historyCtr = HistoryCtr()..start();
        case .later:
          laterCtr = LaterCtr()..start();
        case .sub:
          subCtr = SubCtr()..start();
      }
    }
  }

  @override
  void initialize() {
    super.initialize();
    _initTabs();
    if (isLogin) {
      profile.refreshProfile();
      queryUserStatOwner();
      tabCtr().forEach((ctr) => ctr.queryData());
    }
  }

  bool get isLogin => profile.isLogin.value;

  Future<void> queryUserStatOwner() async {
    final version = ++_statsRequest;
    final main = activeAccounts.main;
    final res = await UserHttp.userStatOwner();
    if (disposed ||
        version != _statsRequest ||
        !identical(main, activeAccounts.main)) {
      return;
    }
    if (res case Success(:final response)) {
      userStat.value = response;
    }
  }

  void push(String name) {
    late final mid = userInfo.value.mid;
    if (isLogin && mid != null) {
      nav.open<void>(RouteId.values.byName(name), parameters: {'mid': '$mid'});
    }
  }

  void onLogin([bool longPress = false]) {
    if (!profile.isLogin.value || longPress) {
      nav.open<void>(RouteId.loginPage);
    } else {
      nav.space(userInfo.value.mid);
    }
  }

  @override
  Future<void> onRefresh({bool isManual = true}) {
    if (disposed || !profile.isLogin.value) {
      return Future.syncValue(null);
    }
    return Future.wait([
      if (isManual) profile.refreshProfile(),
      queryUserStatOwner(),
      ...tabCtr().map((ctr) => ctr.onRefresh(isManual: isManual)),
    ]);
  }

  @override
  void onChangeAccount(bool isLogin) {
    _statsRequest++;
    userStat.value = const UserStat();
    for (final section in tabCtr()) {
      section.resetAccount();
    }
    if (isLogin) onRefresh(isManual: false);
  }
}

const _ps = 20;

mixin MineRefreshMixin<R, T> on ListPageModel<R, T> {
  int? count;

  void resetAccount() {
    pageRead.invalidate();
    count = null;
    loadingState.value = LoadingState.loading();
  }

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
      return super.onRefresh().whenComplete(() {
        if (!disposed) scrollController.jumpToTop();
      });
    }
    return super.onRefresh();
  }
}

class FavCtr extends ListPageModel<FavFolderData, FavFolderInfo>
    with MineRefreshMixin {
  @override
  List<FavFolderInfo>? getDataList(FavFolderData response) {
    count = response.count;
    if (response.hasMore == false) isEnd = true;
    return response.list;
  }

  @override
  Future<LoadingState<FavFolderData>> customGetData() =>
      FavHttp.userfavFolder(pn: page, ps: _ps, mid: activeAccounts.main.mid);
}

class HistoryCtr extends ListPageModel<HistoryData, HistoryItemModel>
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
    account: activeAccounts.history,
  );

  @override
  Future<void> onRefresh({bool isManual = true}) {
    viewAt = null;
    max = null;
    return super.onRefresh(isManual: isManual);
  }
}

class LaterCtr extends ListPageModel<LaterData, LaterItemModel>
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

class SubCtr extends ListPageModel<SubData, SubItemModel>
    with MineRefreshMixin {
  @override
  List<SubItemModel>? getDataList(SubData response) {
    count = response.count;
    if (response.hasMore == false) isEnd = true;
    return response.list;
  }

  @override
  Future<LoadingState<SubData>> customGetData() =>
      UserHttp.userSubFolder(pn: page, ps: _ps, mid: activeAccounts.main.mid);
}
