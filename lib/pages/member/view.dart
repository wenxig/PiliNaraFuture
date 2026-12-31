import 'dart:math' as math;

import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/dialog/report_member.dart';
import 'package:pilinarafuture/common/widgets/dynamic_sliver_app_bar/dynamic_sliver_app_bar.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart'
    show RefreshGestureRegion;
import 'package:pilinarafuture/common/widgets/gesture/tap_gesture_recognizer.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scroll_behavior.dart'
    show NoOverscrollIndicator;
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/presentation/navigation.dart';
import 'package:pilinarafuture/features/people/presentation/space_navigation.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_medal_wall/data.dart';
import 'package:pilinarafuture/models_new/space/space/data.dart';
import 'package:pilinarafuture/models_new/space/space/reservation_card_list.dart';
import 'package:pilinarafuture/pages/coin_log/controller.dart';
import 'package:pilinarafuture/pages/exp_log/controller.dart';
import 'package:pilinarafuture/pages/log_table/view.dart';
import 'package:pilinarafuture/pages/login_log/controller.dart';
import 'package:pilinarafuture/pages/member/actions.dart';
import 'package:pilinarafuture/pages/member/collection/header.dart';
import 'package:pilinarafuture/pages/member/collection/view.dart';
import 'package:pilinarafuture/pages/member/controller.dart';
import 'package:pilinarafuture/pages/member/widget/medal_wall.dart';
import 'package:pilinarafuture/pages/member/widget/reserve_button.dart';
import 'package:pilinarafuture/pages/member/widget/user_info_card.dart';
import 'package:pilinarafuture/pages/member_cheese/view.dart';
import 'package:pilinarafuture/pages/member_contribute/view.dart';
import 'package:pilinarafuture/pages/member_dynamics/view.dart';
import 'package:pilinarafuture/pages/member_favorite/view.dart';
import 'package:pilinarafuture/pages/member_home/view.dart';
import 'package:pilinarafuture/pages/member_pgc/view.dart';
import 'package:pilinarafuture/pages/member_shop/view.dart';
import 'package:pilinarafuture/pages/member_video_web/archive/view.dart';
import 'package:pilinarafuture/pages/member_video_web/season_series/view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/android/android_helper.dart';
import 'package:pilinarafuture/utils/cache_manager.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';
import 'package:pilinarafuture/utils/link_opener.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

class MemberPage extends StatefulWidget {
  const MemberPage({super.key, required this.mid, this.fromViewAid});
  final int mid;
  final String? fromViewAid;

  @override
  State<MemberPage> createState() => _MemberPageState();
}

class _MemberPageState extends State<MemberPage>
    with TickerProviderStateMixin, ModelOwner {
  final _listKey = GlobalKey();
  late final int _mid;
  SpaceNavigation get _navigation => _userController.navigation;
  late final MemberController _userController;
  PageController? _headerController;
  PageController getHeaderController() =>
      _headerController ??= PageController();

  @override
  void initState() {
    super.initState();
    _mid = widget.mid;
    _userController = own(
      MemberController(mid: _mid, vsync: this, fromViewAid: widget.fromViewAid),
    );
  }

  @override
  void dispose() {
    _headerController?.dispose();
    _headerController = null;
    _cacheFollowTime = null;
    _cacheMedalData = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).colorScheme;
    final padding = MediaQuery.viewPaddingOf(context);
    return Material(
      color: theme.surface,
      child: SignalBuilder(
        builder: (_) => switch (_userController.loadingState.value) {
          Loading() => m3eLoading,
          Success(:final response) => _space(response, theme, padding),
          Failure(:final errMsg) => scrollErrorWidget(
            errMsg: errMsg,
            onReload: _userController.onReload,
          ),
        },
      ),
    );
  }

  Widget _space(SpaceData? response, ColorScheme theme, EdgeInsets padding) {
    final collection = response?.images?.collectionTopSimple;
    final owner = _userController.mid == _userController.account.mid;
    final canOpen = collection != null && (owner || collection.isPublic);
    final width = MediaQuery.widthOf(context);
    final pull = canOpen && collection.images.isNotEmpty && width < 600;
    void open([double? velocity]) {
      if (!canOpen) return;
      final controller = _headerController;
      final page = controller != null && controller.hasClients
          ? controller.page?.round()
          : null;
      nav.open(
        RouteId.memberCollection,
        fade: velocity != null,
        arguments: CollectionArgs(
          mid: _mid,
          isOwner: owner,
          collection: collection,
          initialPage: page ?? 0,
          pullVelocity: velocity,
          onSelected: (index) {
            if (controller != null && controller.hasClients) {
              controller.jumpToPage(index);
            }
          },
        ),
      );
    }

    final scroll = ExtendedNestedScrollView(
      onlyOneScrollInBody: true,
      physics: pull ? const ClampingScrollPhysics() : null,
      key: _navigation.scrollKey,
      scrollBehavior: const NoOverscrollIndicator(),
      pinnedHeaderSliverHeightBuilder: (_) =>
          kToolbarHeight + MediaQuery.viewPaddingOf(context).top,
      headerSliverBuilder: (context, innerBoxIsScrolled) {
        if (response != null) {
          return [
            DynamicSliverAppBar.medium(
              actions: _actions(theme),
              title: Text(_userController.username ?? ''),
              flexibleSpace: SignalBuilder(
                builder: (_) => UserInfoCard(
                  isOwner: owner,
                  relation: _userController.relation.value,
                  card: response.card!,
                  images: response.images!,
                  onFollow: () => _userController.onFollow(context),
                  remark: _userController.remark,
                  onEditRemark: () => _userController.editRemark(context),
                  live: _userController.live,
                  silence: _userController.silence,
                  headerControllerBuilder: getHeaderController,
                  onCollection: canOpen ? open : null,
                  showLiveMedalWall: _showLiveMedalWall,
                  charges: _userController.charges,
                  chargeCount: _userController.chargeCount,
                  guards: _userController.guards,
                  guardCount: _userController.guardCount,
                  hasMedal: _userController.medal == 1,
                ),
              ),
            ),
          ];
        }
        return [
          SliverAppBar(
            pinned: true,
            actions: _actions(theme),
            title: GestureDetector(
              onTap: _userController.onReload,
              behavior: HitTestBehavior.opaque,
              child: Text(_userController.username ?? ''),
            ),
          ),
        ];
      },
      body: _navigation.sections.isNotEmpty
          ? Padding(
              padding: .only(left: padding.left, right: padding.right),
              child: Column(
                children: [
                  if (_navigation.sections.length > 1)
                    SizedBox(
                      height: 45,
                      child: TabBar(
                        labelPadding: .zero,
                        controller: _navigation.primary,
                        tabs: [
                          for (final section in _navigation.sections)
                            Tab(
                              child: Text(
                                section.title ?? '',
                                softWrap: false,
                                overflow: .fade,
                              ),
                            ),
                        ],
                        onTap: _navigation.onTap,
                        dividerColor: theme.outline.withValues(
                          alpha: 0.2,
                        ),
                      ),
                    ),
                  Expanded(
                    child: RefreshGestureRegion(
                      key: _listKey,
                      child: _buildBody,
                    ),
                  ),
                ],
              ),
            )
          : scrollableError,
    );
    if (!pull) return scroll;
    return CollectionPull(
      listKey: _listKey,
      height: collectionHeight(width),
      atTop: () {
        final outer = _navigation.scrollKey.currentState?.outerController;
        return outer != null && outer.hasClients && outer.offset <= 0;
      },
      onOpen: open,
      child: scroll,
    );
  }

  Widget _reserveBtn(List<ReservationCardItem> list, ColorScheme theme) {
    return IconButton(
      tooltip: tr('pages.member.view.tooltip_352cdc80'),
      onPressed: () => _showReserveList(list),
      icon: ReserveButton(
        count: list.length,
        color: theme.onSurfaceVariant,
        child: const Icon(Icons.notifications_none),
      ),
    );
  }

  void _showReserveList(List<ReservationCardItem> list) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: math.min(640, MediaQuery.sizeOf(context).shortestSide),
      ),
      builder: (context) {
        final scheme = ColorScheme.of(context);
        return Padding(
          padding: .only(bottom: MediaQuery.viewPaddingOf(context).bottom + 30),
          child: Column(
            mainAxisSize: .min,
            children: [
              InkWell(
                onTap: () => finishRoute(context),
                borderRadius: Style.bottomSheetRadius,
                child: SizedBox(
                  height: 35,
                  child: Center(
                    child: Container(
                      width: 32,
                      height: 3,
                      decoration: BoxDecoration(
                        color: scheme.outline,
                        borderRadius: const .all(.circular(1.5)),
                      ),
                    ),
                  ),
                ),
              ),
              ...list.map((e) {
                return Builder(
                  builder: (context) {
                    Widget trailing = FilledButton.tonal(
                      onPressed: () async {
                        final isFollow = e.isFollow;
                        final res = await UserHttp.spaceReserve(
                          sid: e.sid!,
                          isFollow: isFollow,
                        );
                        if (res.isSuccess) {
                          e
                            ..total += isFollow ? -1 : 1
                            ..isFollow = !isFollow;
                          if (!context.mounted) return;
                          (context as Element).markNeedsBuild();
                        } else {
                          res.toast();
                        }
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: e.isFollow
                            ? scheme.onInverseSurface
                            : null,
                        foregroundColor: e.isFollow ? scheme.outline : null,
                        tapTargetSize: .shrinkWrap,
                        minimumSize: const Size(68, 40),
                        padding: const .symmetric(horizontal: 10),
                        visualDensity: const .new(horizontal: -2, vertical: -3),
                        shape: const RoundedRectangleBorder(
                          borderRadius: .all(.circular(6)),
                        ),
                      ),
                      child: Text(
                        tr('pages.member.view.text_a586d27e', [
                          e.isFollow
                              ? tr('pages.member.view.argument_a3b445ef')
                              : '',
                        ]),
                        style: const TextStyle(fontSize: 13),
                      ),
                    );
                    if (e.dynamicId?.isNotEmpty ?? false) {
                      trailing = Row(
                        spacing: 8,
                        mainAxisSize: .min,
                        children: [
                          iconButton(
                            tooltip: tr('pages.member.view.tooltip_78435fb4'),
                            size: 32,
                            iconSize: 20,
                            iconColor: scheme.outline,
                            icon: const Icon(Icons.open_in_browser),
                            onPressed: () => openDynamicById(id: e.dynamicId),
                          ),
                          trailing,
                        ],
                      );
                    }
                    return ListTile(
                      dense: true,
                      title: Text(
                        e.name!,
                        style: const TextStyle(fontSize: 14),
                      ),
                      subtitle: Padding(
                        padding: const .only(top: 2.0),
                        child: Text.rich(
                          style: TextStyle(fontSize: 12, color: scheme.outline),
                          TextSpan(
                            children: [
                              TextSpan(
                                text: tr('pages.member.view.text_6335ceca', [
                                  e.descText1 == null ? '' : '${e.descText1}  ',
                                  NumUtils.numFormat(e.total),
                                ]),
                              ),
                              if (e.lotteryPrizeInfo case final lottery?) ...[
                                const TextSpan(text: '\n'),
                                WidgetSpan(
                                  alignment: .middle,
                                  child: Icon(
                                    size: 15,
                                    Icons.card_giftcard,
                                    color: scheme.primary,
                                  ),
                                ),
                                TextSpan(
                                  text: ' ${lottery.text}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.primary,
                                  ),
                                  recognizer:
                                      lottery.jumpUrl?.isNotEmpty == true
                                      ? (NoDeadlineTapGestureRecognizer()
                                          ..onTap = () => nav.open(
                                            RouteId.webview,
                                            parameters: {
                                              'url': lottery.jumpUrl!,
                                            },
                                          ))
                                      : null,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      trailing: trailing,
                    );
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _actions(ColorScheme theme) => [
    if (_userController.reserves?.isNotEmpty ?? false)
      _reserveBtn(_userController.reserves!, theme),
    IconButton(
      tooltip: tr('pages.member.view.tooltip_44ce7ae9'),
      onPressed: () => nav.open(
        RouteId.memberSearch,
        parameters: {'mid': '$_mid', 'uname': '${_userController.username}'},
      ),
      icon: const Icon(Icons.search_outlined),
    ),
    StaticPopupMenuButton(
      icon: const Icon(Icons.more_vert),
      itemBuilder: (_) => <PopupMenuEntry>[
        if (_userController.account.mid != _mid) ...[
          PopupMenuItem(
            onTap: () => _userController.editRemark(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.edit_note, size: 19),
                const SizedBox(width: 10),
                SignalBuilder(
                  builder: (_) => Text(
                    _userController.remark.isEmpty
                        ? tr('pages.member.view.text_7378abf1')
                        : tr('pages.member.view.text_2d22af42'),
                  ),
                ),
              ],
            ),
          ),
          PopupMenuItem(
            onTap: () => _userController.blockUser(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.block, size: 19),
                const SizedBox(width: 10),
                Text(
                  _userController.relation.value != 128
                      ? tr('pages.member.view.text_010bbe20')
                      : tr('pages.member.view.text_9133b614'),
                ),
              ],
            ),
          ),
          if (_userController.account.isLogin &&
              _userController.isFollowed == 1)
            PopupMenuItem(
              onTap: _userController.onRemoveFan,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.remove_circle_outline_outlined, size: 19),
                  const SizedBox(width: 10),
                  Text(tr('pages.member.view.text_3154b4f0')),
                ],
              ),
            ),
        ],
        PopupMenuItem(
          onTap: _userController.shareUser,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.share_outlined, size: 19),
              const SizedBox(width: 10),
              Text(
                _userController.account.mid != _mid
                    ? tr('pages.member.view.text_9e100d70')
                    : tr('pages.member.view.text_6f0f3a22'),
              ),
            ],
          ),
        ),
        if (PlatformUtils.isMobile)
          PopupMenuItem(
            onTap: _createShortcut,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.add_box_outlined, size: 19),
                const SizedBox(width: 10),
                Text(tr('pages.member.view.text_67dbec34')),
              ],
            ),
          ),
        // if (_userController.hasCharge)
        //   PopupMenuItem(
        //     onTap: () => UpowerRankPage.toUpowerRank(
        //       mid: _userController.mid,
        //       name: _userController.username ?? '',
        //       count: _userController.chargeCount,
        //     ),
        //     child: const Row(
        //       mainAxisSize: MainAxisSize.min,
        //       children: [
        //         Icon(Icons.electric_bolt, size: 19),
        //         SizedBox(width: 10),
        //         Text('充电排行榜'),
        //       ],
        //     ),
        //   ),
        // if (_userController.hasGuard)
        //   PopupMenuItem(
        //     onTap: () => MemberGuard.toMemberGuard(
        //       mid: _userController.mid,
        //       name: _userController.username ?? '',
        //       count: _userController.guardCount,
        //     ),
        //     child: const Row(
        //       mainAxisSize: MainAxisSize.min,
        //       children: [
        //         Icon(Icons.anchor, size: 19),
        //         SizedBox(width: 10),
        //         Text('大航海舰队'),
        //       ],
        //     ),
        //   ),
        if (_navigation.posts.isNotEmpty)
          PopupMenuItem(
            onTap: _toWebArchive,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.extension_outlined, size: 19),
                const SizedBox(width: 10),
                Text(tr('pages.member.view.text_184cea2b')),
              ],
            ),
          ),
        if (_userController.account.isLogin)
          if (_userController.mid == _userController.account.mid) ...[
            if ((_userController
                        .loadingState
                        .value
                        .dataOrNull
                        ?.card
                        ?.vip
                        ?.status ??
                    0) >
                0)
              PopupMenuItem(
                onTap: _userController.vipExpAdd,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.upcoming_outlined, size: 19),
                    const SizedBox(width: 10),
                    Text(tr('pages.member.view.text_61a813ea')),
                  ],
                ),
              ),
            PopupMenuItem(
              onTap: () => nav.open(RouteId.loginDevices),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.devices, size: 18),
                  const SizedBox(width: 10),
                  Text(tr('pages.member.view.text_cd438f5d')),
                ],
              ),
            ),
            PopupMenuItem(
              onTap: () => openPage<void>(
                context,
                (_) => const LogPage(create: LoginLogController.new),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.login, size: 18),
                  const SizedBox(width: 10),
                  Text(tr('pages.member.view.text_fa21729e')),
                ],
              ),
            ),
            PopupMenuItem(
              onTap: () => openPage<void>(
                context,
                (_) => const LogPage(create: CoinLogController.new),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(FontAwesomeIcons.b, size: 16),
                  const SizedBox(width: 10),
                  Text(tr('pages.member.view.text_378f344d')),
                ],
              ),
            ),
            PopupMenuItem(
              onTap: () => openPage<void>(
                context,
                (_) => const LogPage(create: ExpLogController.new),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.linear_scale, size: 18),
                  const SizedBox(width: 10),
                  Text(tr('pages.member.view.text_19460e45')),
                ],
              ),
            ),
            PopupMenuItem(
              onTap: () => nav.open(RouteId.fansMedal),
              child: Text(tr('pages.member.view.text_c466d326')),
            ),
            PopupMenuItem(
              onTap: () => nav.open(RouteId.spaceSetting),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.settings_outlined, size: 19),
                  const SizedBox(width: 10),
                  Text(tr('pages.member.view.text_731c8e5a')),
                ],
              ),
            ),
          ] else ...[
            if (_userController.isFollow)
              PopupMenuItem(
                onTap: _showFollowTime,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.more_time_outlined, size: 19),
                    const SizedBox(width: 10),
                    Text(tr('pages.member.view.text_20fa4eab')),
                  ],
                ),
              ),
            const PopupMenuDivider(),
            PopupMenuItem(
              onTap: () => showMemberReportDialog(
                context,
                name: _userController.username,
                mid: _mid,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 19, color: theme.error),
                  const SizedBox(width: 10),
                  Text(
                    tr('pages.member.view.text_d2433b5a'),
                    style: TextStyle(color: theme.error),
                  ),
                ],
              ),
            ),
          ],
      ],
    ),
    const SizedBox(width: 4),
  ];

  Widget get _buildBody => tabBarView(
    hitTestBehavior: .translucent,
    controller: _navigation.primary,
    children: _navigation.sections.map((item) {
      return switch (item.param!) {
        'home' => MemberHome(controller: _userController),
        'dynamic' => MemberDynamicsPage(mid: _mid),
        'contribute' => MemberContribute(
          mid: _mid,
          navigation: _navigation,
          username: _userController.username,
          fromViewAid: _userController.fromViewAid,
        ),
        'bangumi' => MemberBangumi(
          mid: _mid,
          seed: _userController.loadingState.peek().dataOrNull?.season,
        ),
        'favorite' => MemberFavorite(mid: _mid),
        'cheese' => MemberCheese(mid: _mid),
        'shop' => MemberShop(mid: _mid),
        _ => Center(child: Text(item.title ?? '')),
      };
    }).toList(),
  );

  String? _cacheFollowTime;
  Future<void> _showFollowTime() async {
    void onShow() {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(_userController.username ?? ''),
          content: Text(_cacheFollowTime!),
          actions: [
            TextButton(
              onPressed: () => finishRoute(context),
              child: Text(
                tr('pages.member.view.text_3fd47edc'),
                style: TextStyle(color: ColorScheme.of(context).outline),
              ),
            ),
          ],
        ),
      );
    }

    if (_cacheFollowTime != null) {
      onShow();
      return;
    }
    final res = await _userController.relationships.read(_mid);
    if (!_userController.current) return;
    if (res case Success(:final response)) {
      if (response.mtime == null) return;
      _cacheFollowTime = tr('people.followedAt', [
        DateFormatUtils.longFormatDs.format(
          DateTime.fromMillisecondsSinceEpoch(response.mtime! * 1000),
        ),
      ]);
      onShow();
    } else {
      res.toast();
    }
  }

  MedalWallData? _cacheMedalData;
  Future<void> _showLiveMedalWall() async {
    void onShow() {
      if (!mounted) return;
      showDialog(
        context: context,
        builder: (context) => MedalWall(mid: _mid, response: _cacheMedalData!),
      );
    }

    if (_cacheMedalData != null) {
      onShow();
      return;
    }
    SmartDialog.showLoading();
    final res = await LiveHttp.liveMedalWall(mid: _mid);
    SmartDialog.dismiss();
    if (res case Success(:final response)) {
      _cacheMedalData = response;
      onShow();
    } else {
      res.toast();
    }
  }

  void _toWebArchive() {
    final item = _navigation.currentPost;
    final id = item?.seasonId ?? item?.seriesId;
    if (id != null) {
      MemberSSWeb.toMemberSSWeb(
        type: item?.seasonId != null ? .season : .series,
        id: id,
        mid: _mid,
        name: _userController.username ?? '',
      );
      return;
    }
    MemberVideoWeb.toMemberVideoWeb(
      mid: _mid,
      name: _userController.username ?? '',
    );
  }

  void _createShortcut() {
    if (PlatformUtils.isIOS) {
      LinkOpener.open(
        'https://www.bilibili.com/blackboard/disablelink/go-to-up-space.html?mid=$_mid',
      );
    } else if (PlatformUtils.isAndroid) {
      _createShortcutAndroid();
    }
  }

  Future<void> _createShortcutAndroid() async {
    try {
      SmartDialog.showLoading();
      final file = (await CacheManager.manager.getSingleFile(
        '${_userController.userAvatar!}@200w_200h.webp'.http2https,
      ));
      SmartDialog.dismiss();
      PiliAndroidHelper.createShortcut(
        _userController.mid.toString(),
        'bilibili://space/${_userController.mid}',
        _userController.username!,
        file.path,
      );
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }
}
