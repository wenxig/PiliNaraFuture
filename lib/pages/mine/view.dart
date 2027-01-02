import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/player_bar.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/list_tile.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/design/theme_option.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/presentation/anonymity.dart';
import 'package:pilinarafuture/features/accounts/presentation/switcher.dart';
import 'package:pilinarafuture/features/replies/data/archive.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/mine_tab_type.dart';
import 'package:pilinarafuture/models/common/nav_bar_config.dart';
import 'package:pilinarafuture/pages/common/common_page.dart';
import 'package:pilinarafuture/pages/home/view.dart';
import 'package:pilinarafuture/pages/mine/controller.dart';
import 'package:pilinarafuture/pages/mine/widgets/fav_item.dart';
import 'package:pilinarafuture/pages/mine/widgets/history_item.dart';
import 'package:pilinarafuture/pages/mine/widgets/later_item.dart';
import 'package:pilinarafuture/pages/mine/widgets/sub_item.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/refresh.dart';
import 'package:pilinarafuture/presentation/refresh_tabs.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/appearance.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';

class MinePage extends StatefulWidget {
  const MinePage({super.key, this.showBackBtn = false});

  final bool showBackBtn;

  @override
  State<MinePage> createState() => _MediaPageState();
}

class _MediaPageState extends CommonPageState<MinePage>
    with AutomaticKeepAliveClientMixin, ModelOwner {
  @override
  NavigationBarType get destination => .mine;
  @override
  RefreshTarget get actions => controller;

  late final controller = own(MineController(profile: shell.profile));
  late ThemeData theme;

  @override
  bool get wantKeepAlive => true;

  bool get checkPage =>
      shell.navigationBars[0] != NavigationBarType.mine &&
      shell.selectedIndex.value == 0;

  @override
  bool onNotificationType1(UserScrollNotification notification) {
    if (checkPage) {
      return false;
    }
    return super.onNotificationType1(notification);
  }

  @override
  bool onNotificationType2(ScrollNotification notification) {
    if (checkPage) {
      return false;
    }
    return super.onNotificationType2(notification);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final secondary = theme.colorScheme.secondary;
    return Column(
      children: [
        Padding(
          padding: const .symmetric(vertical: 10),
          child: _buildHeaderActions,
        ),
        Expanded(
          child: Material(
            type: .transparency,
            child: AppRefresh(
              key: controller.refreshKey,
              onRefresh: controller.onRefresh,
              child: onBuild(
                ListView(
                  controller: controller.scrollController,
                  padding: const .only(bottom: 150),
                  physics: const AlwaysScrollableScrollPhysics(),
                  children: [
                    _buildUserInfo(theme, secondary),
                    _buildActions(secondary),
                    for (final tab in controller.mineTabs)
                      switch (tab) {
                        .favorite => SignalBuilder(builder: (_) => _buildFav()),
                        .history => SignalBuilder(
                          builder: (_) => _buildHistory(),
                        ),
                        .later => SignalBuilder(builder: (_) => _buildLater()),
                        .sub => SignalBuilder(builder: (_) => _buildSub()),
                      },
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActions(Color primary) {
    return Row(
      mainAxisAlignment: .spaceEvenly,
      children: controller.list
          .map(
            (e) => Flexible(
              child: InkWell(
                onTap: e.onTap,
                borderRadius: Style.mdRadius,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 80),
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: Column(
                      spacing: 6,
                      mainAxisSize: .min,
                      mainAxisAlignment: .center,
                      children: [
                        Icon(e.icon, color: primary),
                        Text(e.title, style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }

  Widget get _buildHeaderActions {
    const iconSize = 22.0;
    const padding = EdgeInsets.all(8);
    const style = ButtonStyle(tapTargetSize: .shrinkWrap);
    return PlayerBar(
      left: widget.showBackBtn
          ? const Padding(
              padding: EdgeInsets.only(left: 8),
              child: BackButton(),
            )
          : const SizedBox.shrink(),
      right: Row(
        spacing: 5,
        mainAxisSize: .min,
        children: [
          if (!shell.hasHome) ...[
            IconButton(
              iconSize: iconSize,
              padding: padding,
              style: style,
              tooltip: tr('pages.mine.view.tooltip_44ce7ae9'),
              onPressed: () => nav.open<void>(RouteId.search),
              icon: const Icon(Icons.search),
            ),
            msgBadge(shell),
          ],
          if (savedReplies.enabled)
            IconButton(
              iconSize: iconSize,
              padding: padding,
              style: style,
              tooltip: tr('pages.mine.view.tooltip_442957cd'),
              onPressed: () => nav.open<void>(RouteId.myReply),
              icon: const Icon(Icons.message_outlined),
            ),
          ValueListenableBuilder(
            valueListenable: activeAccounts.anonymity,
            builder: (_, anonymity, _) {
              return IconButton(
                iconSize: iconSize,
                padding: padding,
                style: style,
                tooltip: tr('pages.mine.view.tooltip_c20bae9f', [
                  anonymity
                      ? tr('pages.mine.view.argument_498e1d59')
                      : tr('pages.mine.view.argument_f88182fc'),
                ]),
                onPressed: toggleAnonymity,
                icon: anonymity
                    ? const Icon(MdiIcons.incognito)
                    : const Icon(MdiIcons.incognitoOff),
              );
            },
          ),
          IconButton(
            iconSize: iconSize,
            padding: padding,
            style: style,
            tooltip: tr('pages.mine.view.tooltip_e0351ba2'),
            onPressed: () => showAccountSwitcher(context),
            icon: const Icon(Icons.switch_account_outlined),
          ),
          ListenableBuilder(
            listenable: appTheme,
            builder: (_, _) => IconButton(
              iconSize: iconSize,
              padding: padding,
              style: style,
              tooltip: tr('pages.mine.view.tooltip_80dfb1c7', [
                nextTheme.label,
              ]),
              onPressed: () => selectTheme(nextTheme),
              icon: activeTheme.icon,
            ),
          ),
          IconButton(
            iconSize: iconSize,
            padding: padding,
            style: style,
            tooltip: tr('pages.mine.view.tooltip_df3d58c7'),
            onPressed: () =>
                nav.open<void>(RouteId.setting, preventDuplicates: false),
            icon: const Icon(Icons.settings_outlined),
          ),
          const SizedBox(width: 16),
        ],
      ),
    );
  }

  Widget _buildUserInfo(ThemeData theme, Color secondary) {
    final style = TextStyle(
      fontSize: theme.textTheme.titleMedium!.fontSize,
      fontWeight: FontWeight.bold,
    );
    final labelStyle = theme.textTheme.labelMedium!.copyWith(
      color: theme.colorScheme.outline,
    );
    final coinLabelStyle = TextStyle(
      fontSize: theme.textTheme.labelMedium!.fontSize,
      color: theme.colorScheme.outline,
    );
    final coinValStyle = TextStyle(
      fontSize: theme.textTheme.labelMedium!.fontSize,
      fontWeight: FontWeight.bold,
      color: secondary,
    );
    return SignalBuilder(
      builder: (_) {
        final userInfo = controller.userInfo.value;
        final levelInfo = userInfo.levelInfo;
        final hasLevel = levelInfo != null;
        final isVip = userInfo.vipStatus != null && userInfo.vipStatus! > 0;
        final userStat = controller.userStat.value;
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PressTarget(
              behavior: .opaque,
              onTap: controller.onLogin,
              onLongPress: () {
                Feedback.forLongPress(context);
                controller.onLogin(true);
              },
              onSecondaryTap: PlatformUtils.isMobile
                  ? null
                  : () => controller.onLogin(true),
              child: Row(
                mainAxisSize: .min,
                children: [
                  const SizedBox(width: 20),
                  userInfo.face != null
                      ? PendantAvatar(
                          userInfo.face,
                          size: 55,
                          badgeSize: 19,
                          vipStatus: userInfo.vipStatus,
                          pendantImage: userInfo.pendantImage,
                        )
                      : ClipOval(
                          child: Image.asset(
                            width: 55,
                            height: 55,
                            cacheHeight: 55.cacheSize(context),
                            Assets.avatarPlaceHolder,
                            semanticLabel: tr(
                              'pages.mine.view.semanticlabel_70747c9a',
                            ),
                          ),
                        ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      mainAxisSize: .min,
                      mainAxisAlignment: .center,
                      crossAxisAlignment: .start,
                      children: [
                        Row(
                          spacing: 6,
                          children: [
                            Flexible(
                              child: Text(
                                userInfo.uname ??
                                    (controller.isLogin
                                        ? tr('pages.mine.view.text_bd463461', [
                                            userInfo.mid,
                                          ])
                                        : tr('pages.mine.view.text_a6d06e2c')),
                                style: theme.textTheme.titleMedium!.copyWith(
                                  height: 1,
                                  color: isVip && userInfo.vipType == 2
                                      ? theme.colorScheme.vipColor
                                      : null,
                                ),
                                maxLines: 1,
                                overflow: .ellipsis,
                              ),
                            ),
                            BiliUtils.levelPicture(
                              levelInfo?.currentLevel ?? 0,
                              isSeniorMember: userInfo.isSeniorMember == 1,
                              height: 10,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: tr('pages.mine.view.text_a6f2850e'),
                                style: coinLabelStyle,
                              ),
                              TextSpan(
                                text: userInfo.money?.toString() ?? '-',
                                style: coinValStyle,
                              ),
                              TextSpan(
                                text: tr('pages.mine.view.text_4717039f'),
                                style: coinLabelStyle,
                              ),
                              TextSpan(
                                text: levelInfo?.currentExp?.toString() ?? '-',
                                style: coinValStyle,
                              ),
                              TextSpan(
                                text: "/${levelInfo?.nextExp ?? '-'}",
                                style: coinLabelStyle,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 225),
                          child: LinearProgressIndicator(
                            minHeight: 2.25,
                            value: hasLevel
                                ? levelInfo.currentExp! / levelInfo.nextExp!
                                : 0,
                            backgroundColor: theme.colorScheme.outline
                                .withValues(
                                  alpha: 0.4,
                                ),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              secondary,
                            ),
                            stopIndicatorColor: Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: .spaceEvenly,
              children: [
                _btn(
                  count: userStat.dynamicCount,
                  countStyle: style,
                  name: tr('profile.posts'),
                  labelStyle: labelStyle,
                  onTap: () => controller.push('memberDynamics'),
                ),
                _btn(
                  count: userStat.following,
                  countStyle: style,
                  name: tr('profile.following'),
                  labelStyle: labelStyle,
                  onTap: () => controller.push('follow'),
                ),
                _btn(
                  count: userStat.follower,
                  countStyle: style,
                  name: tr('profile.followers'),
                  labelStyle: labelStyle,
                  onTap: () => controller.push('fan'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _btn({
    required int? count,
    required TextStyle countStyle,
    required String name,
    required TextStyle? labelStyle,
    required VoidCallback onTap,
  }) {
    return Flexible(
      child: InkWell(
        onTap: onTap,
        borderRadius: Style.mdRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 80),
          child: AspectRatio(
            aspectRatio: 1,
            child: Column(
              spacing: 4,
              mainAxisSize: .min,
              mainAxisAlignment: .center,
              children: [
                Text(count?.toString() ?? '-', style: countStyle),
                Text(name, style: labelStyle),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _autoRefresh(MineRefreshMixin<Object?, Object?> tab) {
    if (mounted && controller.isLogin && !tab.disposed) {
      tab.onRefresh(isManual: false);
    }
  }

  Widget _buildFav() {
    return _buildTab(
      .favorite,
      controller.favCtr!,
      itemBuilder: (element) => FavFolderItem(
        item: element,
        onPop: () => _autoRefresh(controller.favCtr!),
      ),
      onPushDetail: () => nav
          .open<void>(RouteId.fav)
          ?.whenComplete(() => _autoRefresh(controller.favCtr!)),
    );
  }

  Widget _buildHistory() {
    return _buildTab(
      .history,
      controller.historyCtr!,
      itemBuilder: (element) => MineHistoryItem(
        item: element,
        onPop: () => _autoRefresh(controller.historyCtr!),
      ),
      onPushDetail: () => nav
          .open<void>(RouteId.history)
          ?.whenComplete(() => _autoRefresh(controller.historyCtr!)),
    );
  }

  Widget _buildLater() {
    return _buildTab(
      .later,
      controller.laterCtr!,
      itemBuilder: (element) => MineLaterItem(
        item: element,
        onPop: () => _autoRefresh(controller.laterCtr!),
      ),
      onPushDetail: () => nav
          .open<void>(RouteId.later)
          ?.whenComplete(() => _autoRefresh(controller.laterCtr!)),
    );
  }

  Widget _buildSub() {
    return _buildTab(
      .sub,
      controller.subCtr!,
      itemBuilder: (element) => MineSubItem(
        item: element,
        onPop: () => _autoRefresh(controller.subCtr!),
      ),
      onPushDetail: () => nav
          .open<void>(RouteId.subscription)
          ?.whenComplete(() => _autoRefresh(controller.subCtr!)),
    );
  }

  Widget _buildTab<R, T>(
    MineTabType tab,
    MineRefreshMixin<R, T> tabCtr, {
    required Widget Function(T element) itemBuilder,
    required VoidCallback onPushDetail,
  }) {
    final Widget child;
    switch (tabCtr.loadingState.value) {
      case Loading():
        return const SizedBox.shrink();
      case Success(:final response):
        if (response == null || response.isEmpty) {
          return const SizedBox.shrink();
        }
        child = SizedBox(
          height: 180,
          child: ListView.separated(
            itemCount: response.length,
            controller: tabCtr.scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const .only(left: 20, top: 10, right: 20),
            itemBuilder: (context, index) {
              if (index == response.length - 1) {
                tabCtr.onLoadMore();
              }
              return SizedBox(width: 180, child: itemBuilder(response[index]));
            },
            scrollDirection: .horizontal,
            separatorBuilder: (_, _) => const SizedBox(width: 14),
          ),
        );
      case Failure(:final errMsg):
        if (errMsg == null) return const SizedBox.shrink();
        child = SizedBox(
          height: 160,
          child: Center(child: Text(errMsg, textAlign: .center)),
        );
    }
    final secondary = theme.colorScheme.secondary;
    return Column(
      children: [
        Divider(
          height: 20,
          color: theme.colorScheme.outline.withValues(alpha: 0.1),
        ),
        AppListTile(
          dense: true,
          onTap: onPushDetail,
          title: Padding(
            padding: const EdgeInsets.only(left: 10),
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '${tab.label}  ',
                    style: const TextStyle(fontSize: 16, fontWeight: .bold),
                  ),
                  if (tabCtr.count != null)
                    TextSpan(
                      text: '${tabCtr.count}  ',
                      style: TextStyle(color: secondary),
                    ),
                  WidgetSpan(
                    child: Icon(
                      Icons.arrow_forward_ios,
                      size: 18,
                      color: secondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          trailing: IconButton(
            tooltip: tr('pages.mine.view.tooltip_aee88743'),
            onPressed: tabCtr.onRefresh,
            icon: const Icon(Icons.refresh, size: 20),
          ),
        ),
        child,
      ],
    );
  }
}
