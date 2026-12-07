import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/custom_height_widget.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/pages/common/common_page.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/pages/home/home_preview_scope.dart';
import 'package:pilinarafuture/pages/main/controller.dart';
import 'package:pilinarafuture/pages/mine/controller.dart';
import 'package:pilinarafuture/pages/quick_nav/view.dart';
import 'package:pilinarafuture/utils/accounts.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
import 'package:pilinarafuture/utils/extension/size_ext.dart';
import 'package:pilinarafuture/utils/feed_back.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

/// 0.2.0-beta：头像统一直接跳个人档案页，不再只是切到「我的」tab。
/// 未登录则去登录页；与 MineController.onLogin 的行为一致。
void openMemberProfile() {
  if (Accounts.main.isLogin) {
    Get.toNamed('/member?mid=${Accounts.main.mid}');
  } else {
    Get.toNamed('/loginPage');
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
      tabBar = Material(
        color: _colorScheme.surface,
        child: tabBar,
      );
    }
    return HomePreviewScope(
      enabled: widget.preview,
      child: Column(
        children: [
          if (!_mainController.useSideBar &&
              MediaQuery.sizeOf(context).isPortrait)
            customAppBar(),
          tabBar,
          Expanded(
            child: onBuild(
              tabBarView(
                controller: _homeController.tabController,
                children: _homeController.tabs.map((e) => e.page).toList(),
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
        return Obx(
          () {
            final offset = barOffset.value;
            return CustomHeightWidget(
              offset: Offset(0, -offset),
              height: Style.topBarHeight - offset,
              child: Padding(
                padding: padding,
                child: child,
              ),
            );
          },
        );
      }
      if (_homeController.showTopBar case final showTopBar?) {
        return Obx(() {
          final showSearchBar = showTopBar.value;
          return AnimatedOpacity(
            opacity: showSearchBar ? 1 : 0,
            duration: const Duration(milliseconds: 300),
            child: AnimatedContainer(
              curve: Curves.easeInOutCubicEmphasized,
              duration: const Duration(milliseconds: 500),
              height: showSearchBar ? Style.topBarHeight : 0,
              padding: padding,
              child: child,
            ),
          );
        });
      }
    }
    return Container(
      height: Style.topBarHeight,
      padding: padding,
      child: child,
    );
  }

  /// 统一搜索入口：与侧边栏放大镜**完全一致**的裸路由调用。
  ///
  /// 0.2.0-beta 修「按搜索会卡」：之前带 parameters: {hintText: ...}，
  /// GetX 要额外解析路由参数并写全局 Get.parameters，侧边栏却是裸
  /// Get.toNamed('/search')，两条路径开销不同，点小按钮就会顿一下。
  /// 现在所有入口都走裸路由；大搜索框仍显示默认热搜词，只是不传进搜索页。
  void _openSearch() {
    Get.toNamed('/search');
  }

  /// 标签栏右侧的顶栏快捷栏。
  ///
  /// 用 Obx 订阅 navLayoutTick：切换底栏 / 侧边栏形态立即跟着变。
  ///  · 底栏 + 竖屏：搜索 + 快捷导航（大顶栏已有通知与头像，不重复）
  ///  · 底栏 + 横屏：搜索 + 通知 + 头像 + 快捷导航（补齐横屏缺的入口）
  ///  · 侧边栏模式：只留快捷导航（侧栏自带搜索 / 通知 / 头像）
  Widget _quickActions() {
    return Obx(() {
      _mainController.navLayoutTick.value;
      final useBottomNav = _mainController.useBottomNav;
      final showFull = useBottomNav && !MediaQuery.sizeOf(context).isPortrait;
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (useBottomNav)
            _iconBtn(
              tooltip: '搜索',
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
            tooltip: '快捷导航',
            icon: Icons.apps_outlined,
            onPressed: () => showQuickNav(context),
          ),
        ],
      );
    });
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
            splashColor: _colorScheme.primaryContainer.withValues(
              alpha: 0.3,
            ),
            onTap: _openSearch,
            child: Row(
              children: [
                const SizedBox(width: 14),
                Icon(
                  Icons.search_outlined,
                  color: _colorScheme.onSecondaryContainer,
                  semanticLabel: '搜索',
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Obx(
                    () => Text(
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
    label: "我的",
    child: Obx(
      () {
        if (mainController.accountService.isLogin.value) {
          return Stack(
            clipBehavior: .none,
            children: [
              NetworkImgLayer(
                type: .avatar,
                width: 34,
                height: 34,
                src: mainController.accountService.face.value,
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
                child: Obx(
                  () => MineController.anonymity.value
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
            tooltip: '点击登录',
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
  return Obx(
    () {
      if (mainController.accountService.isLogin.value) {
        final count = mainController.msgUnReadCount.value;
        final isNumBadge = mainController.msgBadgeMode == .number;
        return IconButton(
          tooltip: '消息',
          onPressed: () {
            mainController
              ..clearUnreadMsg()
              ..lastCheckUnreadAt = DateTime.now().millisecondsSinceEpoch;
            Get.toNamed('/whisper');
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
