import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nativeapi/nativeapi.dart' as nativeapi;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/floating_navigation_bar.dart';
import 'package:pilinarafuture/common/widgets/flutter/pop_scope.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/main_layout.dart';
import 'package:pilinarafuture/common/widgets/route_aware_mixin.dart';
import 'package:pilinarafuture/design/motion/bars.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/features/replies/presentation/model_prompt.dart';
import 'package:pilinarafuture/features/shell/presentation/destination_icons.dart';
import 'package:pilinarafuture/features/shell/presentation/session.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/pages/dynamics/view.dart';
import 'package:pilinarafuture/pages/home/view.dart';
import 'package:pilinarafuture/pages/main/controller.dart';
import 'package:pilinarafuture/pages/mine/view.dart';
import 'package:pilinarafuture/pages/setting/pages/ai_reply_setting.dart';
import 'package:pilinarafuture/pages/shorts/view.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/mobile_observer.dart';
import 'package:pilinarafuture/utils/update.dart';

class MainApp extends StatefulWidget {
  const MainApp({super.key});

  @override
  State<MainApp> createState() => _MainAppState();
}

class _MainAppState extends PopScopeState<MainApp>
    with
        RouteAware,
        RouteAwareMixin,
        WidgetsBindingObserver,
        SingleTickerProviderStateMixin,
        ModelOwner {
  late final _shell = context.shell;
  late final MainController _mainController;
  late EdgeInsets _padding;
  late ColorScheme _colorScheme;
  Brightness? _brightness;

  @override
  bool get initCanPop => false;

  @override
  void initState() {
    super.initState();
    _mainController = own(MainController(_shell, this));
    _scheduleStartup();
    addObserverMobile(this);
    if (PlatformUtils.isMacOS) {
      HardwareKeyboard.instance.addHandler(_handleKeyEvent);
    }
  }

  bool _scheduled = false;
  bool _startupDone = false;

  void _scheduleStartup() {
    if (_scheduled || _startupDone) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!mounted || ModalRoute.isCurrentOf(context) == false) return;
        _startupDone = await offerReviewModels(context, () {
          if (mounted) unawaited(openAiReplySettings(context));
        });
        if (mounted && _startupDone && prefs.read(K.autoUpdate)) {
          unawaited(Update.checkUpdate());
        }
      } finally {
        _scheduled = false;
      }
    });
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
  }

  @override
  void didPopNext() {
    _scheduleStartup();
    addObserverMobile(this);
    _mainController
      ..checkUnreadDynamic()
      ..checkDefaultSearch(true)
      ..checkUnread(_shell.bottomAt(context));
    super.didPopNext();
  }

  @override
  void didPushNext() {
    removeObserverMobile(this);
    super.didPushNext();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _scheduleStartup();
      _mainController
        ..checkUnreadDynamic()
        ..checkDefaultSearch(true)
        ..checkUnread(_shell.bottomAt(context));
    }
  }

  @override
  void dispose() {
    if (PlatformUtils.isMacOS) {
      HardwareKeyboard.instance.removeHandler(_handleKeyEvent);
    }
    removeObserverMobile(this);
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
    if (prefs.read(K.directExitOnBack)) {
      _onBack();
    } else {
      if (_shell.selectedIndex.value != 0) {
        _mainController.setIndex(0);
        _shell.revealBars();
      } else {
        _onBack();
      }
    }
  }

  Widget? get _bottomNav {
    Widget? bottomNav;
    if (_shell.navigationBars.length > 1) {
      if (_shell.layout.floating) {
        bottomNav = SignalBuilder(
          builder: (_) => FloatingNavigationBar(
            style: _shell.layout.style,
            onDestinationSelected: _mainController.setIndex,
            selectedIndex: _shell.selectedIndex.value,
            // 胶囊离屏幕底边也腾出一点空间（默认 8 → 12）。
            bottomPadding: 12,
            destinations: _shell.navigationBars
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
      } else if (_shell.layout.materialYou) {
        bottomNav = SignalBuilder(
          builder: (_) => NavigationBar(
            animationDuration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : AppMotion.standard,
            maintainBottomViewPadding: true,
            onDestinationSelected: _mainController.setIndex,
            selectedIndex: _shell.selectedIndex.value,
            destinations: _shell.navigationBars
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
        bottomNav = SignalBuilder(
          builder: (_) => BottomNavigationBar(
            currentIndex: _shell.selectedIndex.value,
            onTap: _mainController.setIndex,
            iconSize: 16,
            selectedFontSize: 12,
            unselectedFontSize: 12,
            type: .fixed,
            items: _shell.navigationBars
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
    if (_shell.navigationBars.length > 1) {
      if ((MediaQuery.sizeOf(context).shortestSide >= 600) &&
          _shell.optTabletNav) {
        return Padding(
          padding: const .only(top: 25),
          child: MediaQuery.removePadding(
            context: context,
            removeRight: true,
            child: SignalBuilder(
              builder: (_) => DrawerTheme(
                data: DrawerThemeData(
                  width: (_shell.hideSideBarLabel ? 80 : 130) + _padding.left,
                ),
                child: NavigationDrawer(
                  flex: 5,
                  backgroundColor: Colors.transparent,
                  onDestinationSelected: _mainController.setIndex,
                  selectedIndex: _shell.selectedIndex.value,
                  header: Expanded(flex: 4, child: userAndSearchVertical()),
                  tilePadding: const .symmetric(vertical: 5, horizontal: 12),
                  indicatorShape: _shell.hideSideBarLabel
                      ? const RoundedRectangleBorder(
                          borderRadius: .all(.circular(12)),
                        )
                      : const RoundedRectangleBorder(
                          borderRadius: .all(.circular(16)),
                        ),
                  children: _shell.navigationBars
                      .map(
                        (e) => NavigationDrawerDestination(
                          label: _shell.hideSideBarLabel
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
      return SignalBuilder(
        builder: (_) => NavigationRail(
          groupAlignment: 0.5,
          labelType: _shell.hideSideBarLabel ? .none : .selected,
          leading: userAndSearchVertical(),
          backgroundColor: Colors.transparent,
          onDestinationSelected: _mainController.setIndex,
          selectedIndex: _shell.selectedIndex.value,
          destinations: _shell.navigationBars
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
    return SignalBuilder(
      builder: (_) {
        Widget child;
        final pages = [
          for (final type in _shell.navigationBars)
            switch (type) {
              .home => const HomePage(),
              .dynamics => const DynamicsPage(),
              .mine => const MinePage(),
              .shorts => ShortsPage(
                active:
                    _shell.navigationBars[_shell.selectedIndex.value] == type,
              ),
            },
        ];
        if (_mainController.tabController != null) {
          child = TabBarView(
            controller: _mainController.tabController!,
            physics: const NeverScrollableScrollPhysics(),
            scrollDirection: _shell.bottomAt(context) ? .horizontal : .vertical,
            children: pages,
          );
        } else {
          child = PageView(
            controller: _mainController.pageController!,
            physics: const NeverScrollableScrollPhysics(),
            children: pages,
          );
        }

        Widget? sideBar;
        Widget? bottomNav;
        final EdgeInsets padding;
        if (_shell.bottomAt(context)) {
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

        final body = Padding(
          padding: padding,
          child: FeatureScope(value: _mainController.panes, child: child),
        );
        Widget buildLayout(double hiddenFraction) => MainLayout(
          sideBar: sideBar,
          bottomNav: bottomNav,
          reserveForBottomNav: bottomNav != null,
          bottomNavGap: bottomNav != null && _shell.layout.floating
              ? 10.0
              : 0.0,
          bottomNavHiddenFraction: hiddenFraction,
          bottomSafeArea: _padding.bottom,
          body: body,
        );

        final Widget mainLayout;
        if (bottomNav != null && _shell.hideBottomBar) {
          if (_shell.barOffset case final barOffset?) {
            mainLayout = SignalBuilder(
              builder: (_) => buildLayout(barOffset.value / Style.topBarHeight),
            );
          } else if (_shell.showBottomBar case final showBottomBar?) {
            mainLayout = SignalBuilder(
              builder: (_) => BarHideTransition(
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
          child: prefs.read(K.enableGradientBg)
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
              systemNavigationBarIconBrightness:
                  _colorScheme.brightness.reverse,
            ),
            child: child,
          );
        }

        return child;
      },
    );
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
        ? SignalBuilder(
            builder: (_) {
              final dynCount = _shell.badges.feed.count.value;
              return Badge(
                isLabelVisible: dynCount > 0,
                label: _shell.badges.feedMode == .number
                    ? Text(dynCount.toString())
                    : null,
                padding: const .symmetric(horizontal: 6),
                child: icon,
              );
            },
          )
        : icon;
  }

  Widget userAndSearchVertical() {
    return Column(
      children: [
        userAvatar(colorScheme: _colorScheme, shell: _shell),
        const SizedBox(height: 8),
        msgBadge(_shell),
        IconButton(
          tooltip: tr('pages.main.view.tooltip_44ce7ae9'),
          icon: Icon(
            Icons.search_outlined,
            semanticLabel: tr('pages.main.view.semanticlabel_44ce7ae9'),
          ),
          onPressed: () => nav.open<void>(RouteId.search),
        ),
      ],
    );
  }
}
