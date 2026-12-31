import 'dart:math' as math;

import 'package:easy_debounce/easy_throttle.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/features/accounts/application/profile.dart';
import 'package:pilinarafuture/features/shell/presentation/badges.dart';
import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/dynamics/controller.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/pages/mine/controller.dart';
import 'package:pilinarafuture/pages/mine/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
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
    with GetSingleTickerProviderStateMixin {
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

  late final ShellBadges badges;
  AccountProfile get profile => mainProfile;
  late final dynamicController = Get.putOrFind(DynamicsController.new);

  late bool hasHome = false;
  late final homeController = Get.putOrFind(HomeController.new);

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

    hasHome = navigationBars.contains(NavigationBarType.home);
    badges =
        ShellBadges(
          hasHome: hasHome,
          hasFeed: navigationBars.contains(NavigationBarType.dynamics),
          profile: profile,
        )..start(
          onFeed:
              navigationBars[selectedIndex.value] == NavigationBarType.dynamics,
        );
  }

  void checkUnreadDynamic() {
    if (Pref.checkDynamic) badges.feed.refresh();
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
    if (shouldCheck &&
        navigationBars[selectedIndex.value] != NavigationBarType.home) {
      return;
    }
    badges.messages.refresh();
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
        badges.feed.clear(visited: true);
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
    badges.dispose();
    barOffset?.dispose();
    controller.dispose();
    super.onClose();
  }
}
