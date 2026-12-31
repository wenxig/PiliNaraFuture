import 'package:easy_debounce/easy_throttle.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/features/shell/presentation/session.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/dynamics/controller.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/pages/mine/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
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

final class MainController extends ViewModel {
  MainController(this.shell, this.vsync);
  final ShellSession shell;
  final TickerProvider vsync;

  late final TabController? tabController;
  late final PageController? pageController;
  late final navigationBars = shell.navigationBars;
  late final selectedIndex = shell.selectedIndex;
  late final dynamicController = Get.putOrFind(DynamicsController.new);
  late final homeController = Get.putOrFind(() => HomeController(shell));

  static const _period = 5 * 60 * 1000;
  late int _lastSelectTime = 0;

  @override
  void initialize() {
    super.initialize();
    if (Pref.autoUpdate) {
      Update.checkUpdate();
    }

    nav.restoreTabs = _restoreTabs;
    shell.selectInitial(nav.mainTab ?? RouteRestoreService.instance.mainTab);
    _selectScene(shell.active);
    final swiping = Pref.mainTabBarView;
    tabController = swiping
        ? _MainTabController(
            vsync: vsync,
            initialIndex: selectedIndex.value,
            length: navigationBars.length,
          )
        : null;
    pageController = swiping
        ? null
        : PageController(initialPage: selectedIndex.value);
  }

  void checkUnreadDynamic() {
    if (Pref.checkDynamic) shell.badges.feed.refresh();
  }

  void checkDefaultSearch([bool shouldCheck = false]) {
    if (shell.hasHome && homeController.enableSearchWord) {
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
    shell.badges.messages.refresh();
  }

  void _restoreTabs(String? main, String? tab) {
    final target = main ?? Pref.defaultHomePage.name;
    final index = navigationBars.indexWhere((e) => e.name == target);
    if (index >= 0 && index != selectedIndex.value) {
      setIndex(index, report: false);
    }
    if (target == 'home' && shell.hasHome) {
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
      if (tabController case final tabs?) {
        tabs.animateTo(value, duration: tabs.animationDuration);
      } else {
        pageController!.jumpToPage(value);
      }
      if (currentNav == NavigationBarType.home) {
        checkDefaultSearch();
        checkUnread();
      } else if (currentNav == NavigationBarType.dynamics) {
        shell.badges.feed.clear(visited: true);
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
  void release() {
    if (nav.restoreTabs == _restoreTabs) nav.restoreTabs = null;
    tabController?.dispose();
    pageController?.dispose();
    super.release();
  }
}
