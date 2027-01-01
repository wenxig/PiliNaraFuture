import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/domain/elapsed.dart';
import 'package:pilinarafuture/features/shell/presentation/session.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/presentation/refresh_tabs.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/services/route_restore_service.dart';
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

final class MainController extends ViewModel
    with RefreshTabs<NavigationBarType> {
  MainController(this.shell, this.vsync);
  final ShellSession shell;
  final TickerProvider vsync;

  late final TabController? tabController;
  late final PageController? pageController;
  late final navigationBars = shell.navigationBars;
  late final selectedIndex = shell.selectedIndex;
  @override
  NavigationBarType get activeTab => shell.active;
  HomeController? get _home => switch (panes[NavigationBarType.home]) {
    final HomeController home => home,
    _ => null,
  };
  Duration? _lastSelect;
  Duration? _lastRefresh;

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
    if (!shouldCheck || activeTab == NavigationBarType.home) {
      _home?.checkSuggestion();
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
    if (target == NavigationBarType.home.name) {
      final restored = HomeTabType.values
          .where((value) => value.name == (tab ?? HomeTabType.rcmd.name))
          .firstOrNull;
      if (restored != null) _home?.select(restored, animate: false);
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
      _lastSelect = null;
      _lastRefresh = null;
      selectedIndex.value = value;
      _selectScene(currentNav);
      RouteRestoreService.instance.updateTabs(main: currentNav.name);
      if (report) {
        nav.selectTab(
          currentNav.name,
          tab: currentNav == NavigationBarType.home
              ? _home?.activeTab.name ?? RouteRestoreService.instance.homeTab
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
    } else if (Pref.enableCurrentPageRefresh) {
      toTopAndRefresh();
    } else {
      const threshold = Duration(milliseconds: 500);
      final now = elapsedTime();
      final previous = _lastSelect;
      _lastSelect = now;
      if (previous == null || now - previous >= threshold) {
        toTopOrRefresh();
      } else if (_lastRefresh == null || now - _lastRefresh! >= threshold) {
        _lastRefresh = now;
        showRefresh();
      }
    }
  }

  bool refreshRecommendations() {
    if (activeTab != NavigationBarType.home ||
        _home?.activeTab != HomeTabType.rcmd) {
      return false;
    }
    showRefresh();
    return true;
  }

  @override
  void release() {
    if (nav.restoreTabs == _restoreTabs) nav.restoreTabs = null;
    tabController?.dispose();
    pageController?.dispose();
    super.release();
  }
}
