import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/custom_height_widget.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/common_page.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/pages/home/home_preview_scope.dart';
import 'package:pilinarafuture/pages/hot/view.dart';
import 'package:pilinarafuture/pages/live/view.dart';
import 'package:pilinarafuture/pages/main/controller.dart';
import 'package:pilinarafuture/pages/pgc/view.dart';
import 'package:pilinarafuture/pages/quick_nav/view.dart';
import 'package:pilinarafuture/pages/rank/view.dart';
import 'package:pilinarafuture/pages/rcmd/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
import 'package:pilinarafuture/utils/extension/size_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

/// 0.2.0-beta：头像统一直接跳个人档案页，不再只是切到「我的」tab。
/// 未登录则去登录页；与 MineController.onLogin 的行为一致。
void openMemberProfile() {
  if (activeAccounts.main.isLogin) {
    nav.space(activeAccounts.main.mid);
  } else {
    nav.open(RouteId.loginPage);
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, this.preview = false});

  final bool preview;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends CommonPageState<HomePage>
    with AutomaticKeepAliveClientMixin {
  late ColorScheme _colorScheme;
  final _homeController = Get.putOrFind(HomeController.new);
  final _mainController = Get.find<MainController>();

  @override
  bool get needsCorrection => _homeController.hideTopBar;

  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _colorScheme = ColorScheme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    Widget tabBar;
    if (_homeController.tabs.length > 1) {
      tabBar = Padding(
        padding: const EdgeInsets.only(top: 4),
        child: SizedBox(
          height: 42,
          width: double.infinity,
          child: TabBar(
            controller: _homeController.tabController,
            tabs: _homeController.tabs.map((e) => Tab(text: e.label)).toList(),
            isScrollable: true,
            dividerColor: Colors.transparent,
            dividerHeight: 0,
            splashBorderRadius: Style.mdRadius,
            tabAlignment: TabAlignment.center,
            onTap: (_) {
              feedBack();
              if (!_homeController.tabController.indexIsChanging) {
                if (Pref.enableCurrentPageRefresh) {
                  _homeController.toTopAndRefresh();
                } else {
                  _homeController.animateToTop();
                }
              }
            },
          ),
        ),
      );
    } else {
      tabBar = const SizedBox(height: 6);
    }

    // 0.2.0-beta：顶栏快捷栏（搜索 / 通知 / 头像 / 快捷导航）。
    // 复用标签栏那一行右侧，不额外占高度，也不随 hideTopBar 收起。
    tabBar = Row(
      children: [
        Expanded(child: tabBar),
        _quickActions(),
      ],
    );
    if (_homeController.hideTopBar && _mainController.barHideType == .instant) {
      tabBar = Material(color: _colorScheme.surface, child: tabBar);
    }
    return HomePreviewScope(
      enabled: widget.preview,
      child: Column(
        children: [
          if (!_mainController.useSideBar &&
              (MediaQuery.orientationOf(context) == Orientation.portrait))
            customAppBar(),
          tabBar,
          Expanded(
            child: onBuild(
              tabBarView(
                controller: _homeController.tabController,
                children: [
                  for (final tab in _homeController.tabs)
                    switch (tab) {
                      .live => const LivePage(),
                      .rcmd => const RcmdPage(),
                      .hot => const HotPage(),
                      .rank => const RankPage(),
                      .bangumi || .cinema => PgcPage(tabType: tab),
                    },
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget customAppBar() {
    const padding = EdgeInsets.fromLTRB(14, 6, 14, 0);
    final child = Row(
      children: [
        searchBar(),
        const SizedBox(width: 4),
        msgBadge(_mainController),
        const SizedBox(width: 8),
        userAvatar(colorScheme: _colorScheme, mainController: _mainController),
      ],
    );
    if (_homeController.hideTopBar) {
      if (_mainController.barOffset case final barOffset?) {
        return SignalBuilder(
          builder: (_) {
            final offset = barOffset.value;
            return CustomHeightWidget(
              offset: Offset(0, -offset),
              height: Style.topBarHeight - offset,
              child: Padding(padding: padding, child: child),
            );
          },
        );
      }
      if (_homeController.showTopBar case final showTopBar?) {
        final duration = MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : AppMotion.layout;
        final bar = Container(
          height: Style.topBarHeight,
          padding: padding,
          child: child,
        );
        return SignalBuilder(
          builder: (_) {
            final showSearchBar = showTopBar.value;
            return AnimatedOpacity(
              opacity: showSearchBar ? 1 : 0,
              duration: duration,
              curve: AppMotion.move,
              child: ClipRect(
                child: AnimatedAlign(
                  alignment: Alignment.bottomCenter,
                  curve: AppMotion.move,
                  duration: duration,
                  heightFactor: showSearchBar ? 1 : 0,
                  child: bar,
                ),
              ),
            );
          },
        );
      }
    }
    return Container(
      height: Style.topBarHeight,
      padding: padding,
      child: child,
    );
  }

  /// 与侧栏共用搜索入口，不将默认热搜词写入地址。
  void _openSearch() {
    nav.open(RouteId.search);
  }

  /// 标签栏右侧的顶栏快捷栏。
  ///
  /// 用 订阅组件 订阅 navLayoutTick：切换底栏 / 侧边栏形态立即跟着变。
  ///  · 底栏 + 竖屏：搜索 + 快捷导航（大顶栏已有通知与头像，不重复）
  ///  · 底栏 + 横屏：搜索 + 通知 + 头像 + 快捷导航（补齐横屏缺的入口）
  ///  · 侧边栏模式：只留快捷导航（侧栏自带搜索 / 通知 / 头像）
  Widget _quickActions() {
    return SignalBuilder(
      builder: (_) {
        _mainController.navLayoutTick.value;
        final useBottomNav = _mainController.useBottomNav;
        final showFull = useBottomNav && !MediaQuery.sizeOf(context).isPortrait;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (useBottomNav)
              _iconBtn(
                tooltip: tr('pages.home.view.tooltip_44ce7ae9'),
                icon: Icons.search_outlined,
                onPressed: _openSearch,
              ),
            if (showFull) msgBadge(_mainController),
            if (showFull)
              Padding(
                padding: const EdgeInsets.only(left: 2),
                child: userAvatar(
                  colorScheme: _colorScheme,
                  mainController: _mainController,
                ),
              ),
            _iconBtn(
              tooltip: tr('pages.home.view.tooltip_89f51bb8'),
              icon: Icons.apps_outlined,
              onPressed: () => showQuickNav(context),
            ),
          ],
        );
      },
    );
  }

  Widget _iconBtn({
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 6, bottom: 2),
      child: SizedBox(
        width: 36,
        height: 36,
        child: IconButton(
          tooltip: tooltip,
          style: IconButton.styleFrom(
            padding: EdgeInsets.zero,
            backgroundColor: _colorScheme.onSecondaryContainer.withValues(
              alpha: 0.05,
            ),
            shape: const CircleBorder(),
          ),
          onPressed: onPressed,
          icon: Icon(
            icon,
            size: 20,
            color: _colorScheme.onSecondaryContainer,
            semanticLabel: tooltip,
          ),
        ),
      ),
    );
  }

  Widget searchBar() {
    const borderRadius = BorderRadius.all(Radius.circular(25));
    return Expanded(
      child: SizedBox(
        height: 44,
        child: Material(
          borderRadius: borderRadius,
          color: _colorScheme.onSecondaryContainer.withValues(alpha: 0.05),
          child: InkWell(
            borderRadius: borderRadius,
            splashColor: _colorScheme.primaryContainer.withValues(alpha: 0.3),
            onTap: _openSearch,
            child: Row(
              children: [
                const SizedBox(width: 14),
                Icon(
                  Icons.search_outlined,
                  color: _colorScheme.onSecondaryContainer,
                  semanticLabel: tr('pages.home.view.semanticlabel_44ce7ae9'),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SignalBuilder(
                    builder: (_) => Text(
                      _homeController.defaultSearch.value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: _colorScheme.outline),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget userAvatar({
  required ColorScheme colorScheme,
  required MainController mainController,
  VoidCallback? onTap,
}) {
  final tap = onTap ?? openMemberProfile;
  return Semantics(
    label: tr('pages.home.view.label_7f1d9dd0'),
    child: SignalBuilder(
      builder: (_) {
        if (mainController.accountService.isLogin.value) {
          return Stack(
            clipBehavior: .none,
            children: [
              PendantAvatar(
                mainController.accountService.face.value,
                size: 34,
                pendantImage:
                    mainController.accountService.userInfo.value.pendantImage,
              ),
              Positioned.fill(
                child: Material(
                  type: .transparency,
                  child: InkWell(
                    onTap: tap,
                    splashColor: colorScheme.primaryContainer.withValues(
                      alpha: 0.3,
                    ),
                    customBorder: const CircleBorder(),
                  ),
                ),
              ),
              Positioned(
                right: -4,
                bottom: -4,
                child: ValueListenableBuilder(
                  valueListenable: activeAccounts.anonymity,
                  builder: (_, anonymous, _) => anonymous
                      ? IgnorePointer(
                          child: Container(
                            padding: const .all(2),
                            decoration: BoxDecoration(
                              shape: .circle,
                              color: colorScheme.secondaryContainer,
                            ),
                            child: Icon(
                              size: 14,
                              MdiIcons.incognito,
                              color: colorScheme.onSecondaryContainer,
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ],
          );
        }
        return SizedBox(
          width: 38,
          height: 38,
          child: IconButton(
            tooltip: tr('pages.home.view.tooltip_a6d06e2c'),
            style: IconButton.styleFrom(
              padding: .zero,
              backgroundColor: colorScheme.onInverseSurface,
            ),
            onPressed: tap,
            icon: Icon(
              Icons.person_rounded,
              size: 22,
              color: colorScheme.primary,
            ),
          ),
        );
      },
    ),
  );
}

Widget msgBadge(MainController mainController) {
  return SignalBuilder(
    builder: (_) {
      if (mainController.accountService.isLogin.value) {
        final count = mainController.msgUnReadCount.value;
        final isNumBadge = mainController.msgBadgeMode == .number;
        return IconButton(
          tooltip: tr('pages.home.view.tooltip_4da199fa'),
          onPressed: () {
            mainController
              ..clearUnreadMsg()
              ..lastCheckUnreadAt = DateTime.now().millisecondsSinceEpoch;
            nav.open(RouteId.whisper);
          },
          icon: Badge(
            isLabelVisible:
                mainController.msgBadgeMode != .hidden && count != null,
            alignment: isNumBadge
                ? const Alignment(0.0, -0.85)
                : const Alignment(1.0, -0.85),
            label: isNumBadge && count != null ? Text(count) : null,
            child: const Icon(Icons.notifications_none),
          ),
        );
      }
      return const SizedBox.shrink();
    },
  );
}
