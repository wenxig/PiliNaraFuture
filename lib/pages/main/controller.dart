import 'dart:async';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:easy_debounce/easy_throttle.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/dyn.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamic_badge_mode.dart';
import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/models/common/msg/msg_unread_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/dynamics/controller.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/pages/mine/controller.dart';
import 'package:pilinarafuture/pages/mine/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/services/account_service.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/update.dart';

// TabBarView reads animationDuration separately when moving its PageView.
class _MainTabController extends TabController {
  _MainTabController({
    required super.vsync,
    required super.initialIndex,
    required super.length,
  });

  @override
  Duration get animationDuration =>
      AppMotion.reduced ? Duration.zero : AppMotion.layout;
}

class MainController extends GetxController
    with GetSingleTickerProviderStateMixin, AccountMixin {
  @override
  final AccountService accountService = Get.find<AccountService>();

  List<NavigationBarType> navigationBars = <NavigationBarType>[];

  Signal<double>? barOffset;
  Signal<bool>? showBottomBar;
  late final bool hideBottomBar;
  late final barHideType = Pref.barHideType;
  bool useBottomNav = false;

  /// 主框架布局刷新信号。设置里改「横屏也用底部导航栏」时 +1，
  /// MainApp.build 订阅它并立即重算 useBottomNav，不用重启。
  final Signal<int> navLayoutTick = signal(0);
  late dynamic controller;
  final Signal<int> selectedIndex = signal(0);

  final Signal<int> dynCount = signal(0);
  late DynamicBadgeMode dynamicBadgeMode;
  late bool checkDynamic = Pref.checkDynamic;
  late int dynamicPeriod = Pref.dynamicPeriod * 60 * 1000;
  late int _lastCheckDynamicAt = 0;
  late bool hasDyn = false;
  late final dynamicController = Get.putOrFind(DynamicsController.new);

  late bool hasHome = false;
  late final homeController = Get.putOrFind(HomeController.new);

  late final disableLikeMsg = Pref.disableLikeMsg;
  late DynamicBadgeMode msgBadgeMode = Pref.msgBadgeMode;
  late Set<MsgUnReadType> msgUnReadTypes = Pref.msgUnReadTypeV2;
  late final Signal<String?> msgUnReadCount = Signal<String?>(null);
  late int lastCheckUnreadAt = 0;

  bool get enableMYBar => Pref.enableMYBar;
  bool get floatingNavBar => Pref.floatingNavBar;
  final Signal<FloatingNavBarStyle> floatingNavBarStyle = signal(
    Pref.floatingNavBarStyle,
  );
  final useSideBar = Pref.useSideBar;
  final hideSideBarLabel = Pref.hideSideBarLabel;
  final mainTabBarView = Pref.mainTabBarView;
  late final optTabletNav = Pref.optTabletNav;

  late bool directExitOnBack = Pref.directExitOnBack;

  static const _period = 5 * 60 * 1000;
  late int _lastSelectTime = 0;

  @override
  void onInit() {
    super.onInit();
    if (Pref.autoUpdate) {
      Update.checkUpdate();
    }

    setNavBarConfig();
    nav.restoreTabs = _restoreTabs;
    final restoredTab = nav.mainTab ?? RouteRestoreService.instance.mainTab;
    final restoredIndex = navigationBars.indexWhere(
      (tab) => tab.name == restoredTab,
    );
    if (restoredIndex >= 0) selectedIndex.value = restoredIndex;
    _selectScene(navigationBars[selectedIndex.value]);

    controller = mainTabBarView
        ? _MainTabController(
            vsync: this,
            initialIndex: selectedIndex.value,
            length: navigationBars.length,
          )
        : PageController(initialPage: selectedIndex.value);

    hideBottomBar =
        !useSideBar && navigationBars.length > 1 && Pref.hideBottomBar;
    if (hideBottomBar) {
      switch (barHideType) {
        case .instant:
          showBottomBar = Signal<bool>(true);
        case .sync:
          barOffset ??= Signal<double>(0.0);
      }
    }

    dynamicBadgeMode = Pref.dynamicBadgeMode;

    hasDyn = navigationBars.contains(NavigationBarType.dynamics);
    if (dynamicBadgeMode != DynamicBadgeMode.hidden) {
      if (hasDyn && navigationBars[selectedIndex.value] != .dynamics) {
        if (checkDynamic) {
          _lastCheckDynamicAt = DateTime.now().millisecondsSinceEpoch;
        }
        getUnreadDynamic();
      }
    }

    hasHome = navigationBars.contains(NavigationBarType.home);
    if (msgBadgeMode != DynamicBadgeMode.hidden) {
      if (hasHome) {
        lastCheckUnreadAt = DateTime.now().millisecondsSinceEpoch;
        queryUnreadMsg();
      }
    }
  }

  Future<int> _msgUnread() async {
    if (msgUnReadTypes.contains(MsgUnReadType.pm)) {
      final res = await MsgHttp.msgUnread();
      if (res case Success(:final response)) {
        return response.followUnread +
            response.unfollowUnread +
            response.bizMsgFollowUnread +
            response.bizMsgUnfollowUnread +
            response.unfollowPushMsg +
            response.customUnread;
      }
    }
    return 0;
  }

  Future<int> _msgFeedUnread() async {
    int count = 0;
    final remainTypes = Set<MsgUnReadType>.from(msgUnReadTypes)
      ..remove(MsgUnReadType.pm);
    if (remainTypes.isNotEmpty) {
      final res = await MsgHttp.msgFeedUnread();
      if (res case Success(:final response)) {
        for (final item in remainTypes) {
          switch (item) {
            case MsgUnReadType.pm:
              break;
            case MsgUnReadType.reply:
              count += response.reply;
              break;
            case MsgUnReadType.at:
              count += response.at;
              break;
            case MsgUnReadType.like:
              if (!disableLikeMsg) count += response.like;
              break;
            case MsgUnReadType.sysMsg:
              count += response.sysMsg;
              break;
          }
        }
      }
    }
    return count;
  }

  void clearUnreadMsg() {
    msgUnReadCount.value = null;
  }

  Future<void> queryUnreadMsg([bool isChangeType = false]) async {
    if (!accountService.isLogin.value ||
        !hasHome ||
        msgUnReadTypes.isEmpty ||
        msgBadgeMode == DynamicBadgeMode.hidden) {
      clearUnreadMsg();
      return;
    }

    final res = await Future.wait([_msgUnread(), _msgFeedUnread()]);

    final count = res.sum;

    final countStr = count == 0
        ? null
        : count > 99
        ? '99+'
        : count.toString();
    if (msgUnReadCount.value == countStr) {
      if (isChangeType) {
        msgUnReadCount.notifyMutation();
      }
    } else {
      msgUnReadCount.value = countStr;
    }
  }

  void getUnreadDynamic() {
    if (!accountService.isLogin.value || !hasDyn) {
      return;
    }
    DynGrpc.dynRed().then((res) {
      if (res != null) {
        setDynCount(res);
      }
    });
  }

  void setDynCount([int count = 0]) {
    if (!hasDyn) return;
    dynCount.value = count;
  }

  void checkUnreadDynamic() {
    if (!hasDyn ||
        !accountService.isLogin.value ||
        dynamicBadgeMode == DynamicBadgeMode.hidden ||
        !checkDynamic) {
      return;
    }
    int now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastCheckDynamicAt >= dynamicPeriod) {
      _lastCheckDynamicAt = now;
      getUnreadDynamic();
    }
  }

  void setNavBarConfig() {
    List<int>? navBarSort = (prefs.stored(K.navBarSort) as List?)?.fromCast();
    late final List<NavigationBarType> navigationBars;
    if (navBarSort == null || navBarSort.isEmpty) {
      navigationBars = NavigationBarType.defaultOrder;
    } else {
      navigationBars = navBarSort
          .map(NavigationBarType.values.elementAt)
          .toList();
    }
    this.navigationBars = navigationBars;
    final defPage = Pref.defaultHomePage;
    selectedIndex.value = math.max(0, navigationBars.indexOf(defPage));
  }

  void checkDefaultSearch([bool shouldCheck = false]) {
    if (hasHome && homeController.enableSearchWord) {
      if (shouldCheck &&
          navigationBars[selectedIndex.value] != NavigationBarType.home) {
        return;
      }
      int now = DateTime.now().millisecondsSinceEpoch;
      if (now - homeController.lateCheckSearchAt >= _period) {
        homeController
          ..lateCheckSearchAt = now
          ..querySearchDefault();
      }
    }
  }

  void checkUnread([bool shouldCheck = false]) {
    if (accountService.isLogin.value &&
        hasHome &&
        msgBadgeMode != DynamicBadgeMode.hidden) {
      if (shouldCheck &&
          navigationBars[selectedIndex.value] != NavigationBarType.home) {
        return;
      }
      int now = DateTime.now().millisecondsSinceEpoch;
      if (now - lastCheckUnreadAt >= _period) {
        lastCheckUnreadAt = now;
        queryUnreadMsg();
      }
    }
  }

  int? _mineIndex;
  void toMinePage() {
    _mineIndex ??= navigationBars.indexOf(NavigationBarType.mine);
    if (_mineIndex != -1) {
      setIndex(_mineIndex!);
    } else {
      Get.to(
        const Material(
          child: ViewSafeArea(
            top: true,
            child: MinePage(showBackBtn: true),
          ),
        ),
      );
    }
  }

  void _restoreTabs(String? main, String? tab) {
    final target = main ?? Pref.defaultHomePage.name;
    final index = navigationBars.indexWhere((e) => e.name == target);
    if (index >= 0 && index != selectedIndex.value) {
      setIndex(index, report: false);
    }
    if (target == 'home' && hasHome) {
      final idx = homeController.tabs.indexWhere(
        (e) => e.name == (tab ?? 'rcmd'),
      );
      if (idx >= 0 && homeController.tabController.index != idx) {
        homeController.tabController.index = idx;
      }
    }
  }

  void _selectScene(NavigationBarType tab) {
    nav.activity.selectRoot(switch (tab) {
      NavigationBarType.home => Scene.home,
      NavigationBarType.dynamics => Scene.dynamics,
      NavigationBarType.shorts => Scene.shorts,
      NavigationBarType.mine => Scene.member,
    });
  }

  void setIndex(int value, {bool report = true}) {
    feedBack();

    final currentNav = navigationBars[value];
    if (value != selectedIndex.value) {
      selectedIndex.value = value;
      _selectScene(currentNav);
      RouteRestoreService.instance.updateTabs(main: currentNav.name);
      if (report) {
        nav.selectTab(
          currentNav.name,
          tab: currentNav == NavigationBarType.home
              ? homeController.tabs[homeController.tabController.index].name
              : null,
        );
      }
      if (mainTabBarView) {
        final tabs = controller as TabController;
        tabs.animateTo(value, duration: tabs.animationDuration);
      } else {
        controller.jumpToPage(value);
      }
      if (currentNav == NavigationBarType.home) {
        checkDefaultSearch();
        checkUnread();
      } else if (currentNav == NavigationBarType.dynamics) {
        setDynCount();
      }
    } else {
      if (Pref.enableCurrentPageRefresh) {
        _refreshCurrentNav(currentNav);
      } else {
        _toTopOrRefreshCurrentNav(currentNav);
      }
    }
  }

  void _toTopOrRefreshCurrentNav(NavigationBarType currentNav) {
    int now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastSelectTime < 500) {
      EasyThrottle.throttle(
        'topOrRefresh',
        const Duration(milliseconds: 500),
        () {
          switch (currentNav) {
            case NavigationBarType.home:
              homeController.showRefresh();
              break;
            case NavigationBarType.dynamics:
              dynamicController.showRefresh();
              break;
            case NavigationBarType.mine:
              Get.putOrFind(MineController.new).onRefresh();
              break;
            case NavigationBarType.shorts:
              break;
          }
        },
      );
    } else {
      switch (currentNav) {
        case NavigationBarType.home:
          homeController.toTopOrRefresh();
          break;
        case NavigationBarType.dynamics:
          dynamicController.toTopOrRefresh();
          break;
        case NavigationBarType.mine:
          Get.putOrFind(MineController.new).toTopOrRefresh();
          break;
        case NavigationBarType.shorts:
          break;
      }
    }
    _lastSelectTime = now;
  }

  void _refreshCurrentNav(NavigationBarType currentNav) {
    switch (currentNav) {
      case NavigationBarType.home:
        homeController.toTopAndRefresh();
        break;
      case NavigationBarType.dynamics:
        dynamicController.toTopAndRefresh();
        break;
      case NavigationBarType.mine:
        Get.putOrFind(MineController.new).toTopAndRefresh();
        break;
      case NavigationBarType.shorts:
        break;
    }
  }

  void setSearchBar() {
    if (hasHome) {
      homeController.showTopBar?.value = true;
    }
  }

  bool refreshRecommendations() {
    if (navigationBars[selectedIndex.value] == NavigationBarType.home &&
        homeController.tabs[homeController.tabController.index] ==
            HomeTabType.rcmd) {
      homeController.showRefresh();
      return true;
    }
    return false;
  }

  @override
  void onClose() {
    nav.restoreTabs = null;
    barOffset?.dispose();
    controller.dispose();
    super.onClose();
  }

  @override
  void onChangeAccount(bool isLogin) {
    if (isLogin) {
      queryUnreadMsg();
      getUnreadDynamic();
    } else {
      setDynCount();
    }
  }
}
