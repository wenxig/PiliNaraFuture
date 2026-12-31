import 'package:pilinarafuture/pages/dynamics/view.dart';
import 'package:pilinarafuture/pages/mine/view.dart';
import 'package:pilinarafuture/pages/main/destination_icons.dart';
import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/utils/write_buffer.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/extension/size_ext.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/pages/shorts/view.dart';

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/floating_navigation_bar.dart';
import 'package:pilinarafuture/common/widgets/flutter/pop_scope.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/main_layout.dart';
import 'package:pilinarafuture/common/widgets/route_aware_mixin.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/pages/home/view.dart';
import 'package:pilinarafuture/pages/main/controller.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/app_scheme.dart';
import 'package:pilinarafuture/utils/desktop/tray_controller.dart';
import 'package:pilinarafuture/utils/desktop/window_controller.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/mobile_observer.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/storage/local_storage.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi/nativeapi.dart' as nativeapi;

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends PopScopeState<MainApp>
    with RouteAware, RouteAwareMixin, WidgetsBindingObserver {
  final _mainController = Get.put(MainController());
  late EdgeInsets _padding;
  late ColorScheme _colorScheme;
  Brightness? _brightness;

  @override
  bool get initCanPop => false;

  @override
  void initState() {
    super.initState();
    addObserverMobile(this);
    if (PlatformUtils.isMacOS) {
      HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    }
    if (PlatformUtils.isDesktop) {
      WindowController.instance.init();
      TrayController.instance.init();
    }
    if (!PlatformUtils.isMacOS) {
      PiliScheme.init();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _padding = MediaQuery.viewPaddingOf(context);
    _colorScheme = ColorScheme.of(context);
    final brightness = _colorScheme.brightness;
    NetworkImgLayer.reduce =
        NetworkImgLayer.reduceLuxColor != null && brightness.isDark;
    if (PlatformUtils.isDesktop) {
      if (_brightness != brightness) {
        _brightness = brightness;
        nativeapi.Application.instance.setBrightness(
          brightness == .dark ? .dark : .light,
        );
      }
    }
    _syncNavLayout(context);
  }

  @override
  void didPopNext() {
    addObserverMobile(this);
    _mainController
      ..checkUnreadDynamic()
      ..checkDefaultSearch(true)
      ..checkUnread(_mainController.useBottomNav);
    super.didPopNext();
  }

  @override
  void didPushNext() {
    removeObserverMobile(this);
    super.didPushNext();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      CoalescingWriter.flushAll();
    }
    if (state == AppLifecycleState.resumed) {
      if (NetworkProxy.current.mode == .system) networkSession.refreshProxy();
      _mainController
        ..checkUnreadDynamic()
        ..checkDefaultSearch(true)
        ..checkUnread(_mainController.useBottomNav);
    }
  }

  @override
  void dispose() {
    if (PlatformUtils.isMacOS) {
      HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    }
    if (PlatformUtils.isDesktop) {
      WindowController.instance.dispose();
      TrayController.instance.dispose();
    }
    removeObserverMobile(this);
    PiliScheme.listener?.cancel();
    appStorage.close();
    super.dispose();
  }

  bool _handleKeyEvent(KeyEvent event) {
    return event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.keyR &&
        HardwareKeyboard.instance.isMetaPressed &&
        _mainController.refreshRecommendations();
  }

  @pragma('vm:prefer-inline')
  static void _onBack() {
    if (PlatformUtils.isAndroid) {
      PiliAndroidHelper.back();
    }
  }

  @override
  void onPopInvokedWithResult(bool didPop, Object? result) {
    if (_mainController.directExitOnBack) {
      _onBack();
    } else {
      if (_mainController.selectedIndex.value != 0) {
        _mainController
          ..setIndex(0)
          ..barOffset?.value = 0.0
          ..showBottomBar?.value = true
          ..setSearchBar();
      } else {
        _onBack();
      }
    }
  }

  Widget? get _bottomNav {
    Widget? bottomNav;
    if (_mainController.navigationBars.length > 1) {
      if (_mainController.floatingNavBar) {
        bottomNav = Obx(
          () => FloatingNavigationBar(
            style: _mainController.floatingNavBarStyle.value,
            onDestinationSelected: _mainController.setIndex,
            selectedIndex: _mainController.selectedIndex.value,
            // 胶囊离屏幕底边也腾出一点空间（默认 8 → 12）。
            bottomPadding: 12,
            destinations: _mainController.navigationBars
                .map(
                  (e) => FloatingNavigationDestination(
                    label: e.label,
                    icon: _buildIcon(type: e),
                    selectedIcon: _buildIcon(type: e, selected: true),
                  ),
                )
                .toList(),
          ),
        );
      } else if (_mainController.enableMYBar) {
        bottomNav = Obx(
          () => NavigationBar(
            animationDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppMotion.standard,
            maintainBottomViewPadding: true,
            onDestinationSelected: _mainController.setIndex,
            selectedIndex: _mainController.selectedIndex.value,
            destinations: _mainController.navigationBars
                .map(
                  (e) => NavigationDestination(
                    label: e.label,
                    icon: _buildIcon(type: e),
                    selectedIcon: _buildIcon(type: e, selected: true),
                  ),
                )
                .toList(),
          ),
        );
      } else {
        bottomNav = Obx(
          () => BottomNavigationBar(
            currentIndex: _mainController.selectedIndex.value,
            onTap: _mainController.setIndex,
            iconSize: 16,
            selectedFontSize: 12,
            unselectedFontSize: 12,
            type: .fixed,
            items: _mainController.navigationBars
                .map(
                  (e) => BottomNavigationBarItem(
                    label: e.label,
                    icon: _buildIcon(type: e),
                    activeIcon: _buildIcon(type: e, selected: true),
                  ),
                )
                .toList(),
          ),
        );
      }
    }

    return bottomNav;
  }

  Widget _sideBar() {
    if (_mainController.navigationBars.length > 1) {
      if ((MediaQuery.sizeOf(context).shortestSide >= 600) &&
          _mainController.optTabletNav) {
        return Padding(
          padding: const .only(top: 25),
          child: MediaQuery.removePadding(
            context: context,
            removeRight: true,
            child: Obx(
              () => DrawerTheme(
                data: DrawerThemeData(
                  width:
                      (_mainController.hideSideBarLabel ? 80 : 130) +
                      _padding.left,
                ),
                child: NavigationDrawer(
                  flex: 5,
                  backgroundColor: Colors.transparent,
                  onDestinationSelected: _mainController.setIndex,
                  selectedIndex: _mainController.selectedIndex.value,
                  header: Expanded(flex: 4, child: userAndSearchVertical()),
                  tilePadding: const .symmetric(vertical: 5, horizontal: 12),
                  indicatorShape: _mainController.hideSideBarLabel
                      ? const RoundedRectangleBorder(
                          borderRadius: .all(.circular(12)),
                        )
                      : const RoundedRectangleBorder(
                          borderRadius: .all(.circular(16)),
                        ),
                  children: _mainController.navigationBars
                      .map(
                        (e) => NavigationDrawerDestination(
                          label: _mainController.hideSideBarLabel
                              ? Semantics(
                                  label: e.label,
                                  child: const SizedBox.shrink(),
                                )
                              : Text(e.label),
                          icon: _buildIcon(type: e),
                          selectedIcon: _buildIcon(type: e, selected: true),
                        ),
                      )
                      .toList(),
                ),
              ),
            ),
          ),
        );
      }
      return Obx(
        () => NavigationRail(
          groupAlignment: 0.5,
          labelType: _mainController.hideSideBarLabel ? .none : .selected,
          leading: userAndSearchVertical(),
          backgroundColor: Colors.transparent,
          onDestinationSelected: _mainController.setIndex,
          selectedIndex: _mainController.selectedIndex.value,
          destinations: _mainController.navigationBars
              .map(
                (e) => NavigationRailDestination(
                  label: Text(e.label),
                  icon: _buildIcon(type: e),
                  selectedIcon: _buildIcon(type: e, selected: true),
                ),
              )
              .toList(),
        ),
      );
    }
    return Container(
      width: 80,
      margin: .only(top: 12 + _padding.top, left: _padding.left),
      child: userAndSearchVertical(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // 订阅布局 tick：设置里改「横屏也用底部导航栏」时即时重建主框架。
      _mainController.navLayoutTick.value;
      _syncNavLayout(context);

      Widget child;
      final pages = [
        for (final type in _mainController.navigationBars)
          switch (type) {
            .home => const HomePage(),
            .dynamics => const DynamicsPage(),
            .mine => const MinePage(),
            .shorts => ShortsPage(
              active:
                  _mainController.navigationBars[_mainController
                      .selectedIndex
                      .value] ==
                  type,
            ),
          },
      ];
      if (_mainController.mainTabBarView) {
        child = TabBarView(
          controller: _mainController.controller,
          physics: const NeverScrollableScrollPhysics(),
          scrollDirection: _mainController.useBottomNav
              ? .horizontal
              : .vertical,
          children: pages,
        );
      } else {
        child = PageView(
          controller: _mainController.controller,
          physics: const NeverScrollableScrollPhysics(),
          children: pages,
        );
      }

      Widget? sideBar;
      Widget? bottomNav;
      final EdgeInsets padding;
      if (_mainController.useBottomNav) {
        bottomNav = _bottomNav;
        if (bottomNav != null) {
          bottomNav = MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: bottomNav,
          );
        }
        // 底栏存在时由 MainLayout 按实测高度避让；没有底栏（单 tab）
        // 则保留系统底部安全区，别让内容贴到 home indicator。
        padding = _padding.copyWith(
          bottom: bottomNav == null ? _padding.bottom : 0,
        );
      } else {
        sideBar = DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(
                color: _colorScheme.outline.withValues(alpha: 0.06),
              ),
            ),
          ),
          child: _sideBar(),
        );
        padding = .only(top: _padding.top, right: _padding.right);
      }

      final body = Padding(padding: padding, child: child);
      Widget buildLayout(double hiddenFraction) => MainLayout(
        sideBar: sideBar,
        bottomNav: bottomNav,
        reserveForBottomNav: bottomNav != null,
        bottomNavGap: bottomNav != null && _mainController.floatingNavBar
            ? 10.0
            : 0.0,
        bottomNavHiddenFraction: hiddenFraction,
        bottomSafeArea: _padding.bottom,
        body: body,
      );

      final Widget mainLayout;
      if (bottomNav != null && _mainController.hideBottomBar) {
        if (_mainController.barOffset case final barOffset?) {
          mainLayout = Obx(
            () => buildLayout(barOffset.value / Style.topBarHeight),
          );
        } else if (_mainController.showBottomBar case final showBottomBar?) {
          mainLayout = Obx(
            () => BottomNavHideTransition(
              shown: showBottomBar.value,
              builder: (_, fraction, _) => buildLayout(fraction),
            ),
          );
        } else {
          mainLayout = buildLayout(0);
        }
      } else {
        mainLayout = buildLayout(0);
      }
      child = Material(
        child: Pref.enableGradientBg
            ? Stack(
                children: [
                  Positioned.fill(child: _gradientBg()),
                  mainLayout,
                ],
              )
            : mainLayout,
      );

      if (PlatformUtils.isMobile) {
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarBrightness: _colorScheme.brightness,
            statusBarIconBrightness: _colorScheme.brightness.reverse,
            systemStatusBarContrastEnforced: false,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: _colorScheme.brightness.reverse,
          ),
          child: child,
        );
      }

      return child;
    });
  }

  /// 决定这一帧用底栏还是侧边栏。
  ///
  /// 上游默认：横屏 / 宽屏自动切成左侧边栏（size.isPortrait）。
  /// 新增开关 alwaysBottomNav 预设开启，横屏也保持图3那种居中胶囊底栏；
  /// 关掉才回到上游的方向 / 宽度判断。用户手动开启「改用侧边栏」时
  /// 优先级最高，仍然强制侧边栏。
  void _syncNavLayout(BuildContext context) {
    if (_mainController.useSideBar) {
      _mainController.useBottomNav = false;
      return;
    }
    if (Pref.alwaysBottomNav) {
      _mainController.useBottomNav = true;
      return;
    }
    final size = MediaQuery.sizeOf(context);
    _mainController.useBottomNav = Pref.autoSideBar
        ? size.width < Pref.sideBarThreshold
        : size.isPortrait;
  }

  Widget _gradientBg() {
    return Opacity(
      opacity: .6,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _colorScheme.primary.withValues(alpha: .6),
              _colorScheme.primaryContainer.withValues(alpha: .6),
              _colorScheme.surface,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: const [.1, .4, .7],
          ),
        ),
      ),
    );
  }

  Widget _buildIcon({required NavigationBarType type, bool selected = false}) {
    final icon = selected ? type.selectIcon : type.icon;
    return type == .dynamics
        ? Obx(() {
            final dynCount = _mainController.dynCount.value;
            return Badge(
              isLabelVisible: dynCount > 0,
              label: _mainController.dynamicBadgeMode == .number
                  ? Text(dynCount.toString())
                  : null,
              padding: const .symmetric(horizontal: 6),
              child: icon,
            );
          })
        : icon;
  }

  Widget userAndSearchVertical() {
    return Column(
      children: [
        userAvatar(colorScheme: _colorScheme, mainController: _mainController),
        const SizedBox(height: 8),
        msgBadge(_mainController),
        IconButton(
          tooltip: tr('pages.main.view.tooltip_44ce7ae9'),
          icon: Icon(
            Icons.search_outlined,
            semanticLabel: tr('pages.main.view.semanticlabel_44ce7ae9'),
          ),
          onPressed: () => nav.open(RouteId.search),
        ),
      ],
    );
  }
}
