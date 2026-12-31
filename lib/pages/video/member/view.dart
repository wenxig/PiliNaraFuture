import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/video_card_h.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart'
    show displacement;
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show platformAlwaysClampingPhysics;
import 'package:pilinarafuture/common/widgets/sliver/sliver_pinned_header.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/user_info_type.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/presentation/following.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/models/member/info.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/pages/fan/view.dart';
import 'package:pilinarafuture/pages/follow/view.dart';
import 'package:pilinarafuture/pages/member_video/widgets/video_card_h_member_video.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/pages/video/member/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:pilinarafuture/utils/extension/get_ext.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class HorizontalMemberPage extends StatefulWidget {
  const HorizontalMemberPage({
    super.key,
    required this.mid,
    required this.videoDetailController,
    required this.ugcIntroController,
  });

  final int mid;
  final VideoDetailController videoDetailController;
  final UgcIntroController ugcIntroController;

  @override
  State<HorizontalMemberPage> createState() => _HorizontalMemberPageState();
}

class _HorizontalMemberPageState extends State<HorizontalMemberPage> {
  late final HorizontalMemberPageController _controller;
  late final account = activeAccounts.main;
  late final String _bvid;
  late ColorScheme colorScheme;
  late final _isRefreshing = Signal<bool>(false);

  @override
  void initState() {
    super.initState();
    _controller = Get.putOrFind(
      () => HorizontalMemberPageController(
        mid: widget.mid,
        currAid: widget.videoDetailController.aid.toString(),
      ),
      tag: widget.videoDetailController.heroTag,
    );
    _bvid = widget.videoDetailController.bvid;
    if (_controller.mid != widget.mid) {
      _controller
        ..mid = widget.mid
        ..currAid = widget.videoDetailController.aid.toString()
        ..onReload();
    } else {
      if (_controller.loadingState.value case Success(:final response?)) {
        final index = response.indexWhere((e) => e.bvid == _bvid);
        if (index > 0) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _controller.scrollController.jumpTo(112.0 * index),
          );
        }
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      child: SignalBuilder(
        builder: (_) => _buildUserPage(_controller.userState.value),
      ),
    );
  }

  Future<void> _loadPrevAndKeepPos() async {
    assert(_controller.hasPrev);
    _isRefreshing.value = true;
    final lastCount = _controller.loadingState.value.dataOrNull?.length;
    await _controller.onRefresh();
    if (mounted) {
      _isRefreshing.value = false;
      final newCount = _controller.loadingState.value.dataOrNull?.length;
      if (lastCount != null && newCount != null && newCount > lastCount) {
        _controller.scrollController.jumpTo((newCount - lastCount) * 112);
      }
    }
  }

  bool onNotification(ScrollEndNotification notification) {
    if (notification.metrics.pixels == 0 &&
        _controller.hasPrev &&
        !_controller.isLoading) {
      _loadPrevAndKeepPos();
    }
    return false;
  }

  Widget _buildUserPage(LoadingState userState) {
    return switch (userState) {
      Loading() => m3eLoading,
      Success(:final response) => Column(
        children: [
          _buildUserInfo(response),
          Expanded(
            child: Stack(
              clipBehavior: .none,
              children: [
                NotificationListener<ScrollEndNotification>(
                  onNotification: onNotification,
                  child: CustomScrollView(
                    physics: platformAlwaysClampingPhysics,
                    controller: _controller.scrollController,
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.only(
                          bottom:
                              MediaQuery.viewPaddingOf(context).bottom + 100,
                        ),
                        sliver: SignalBuilder(
                          builder: (_) =>
                              _buildVideoList(_controller.loadingState.value),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: displacement + 35,
                  child: RefreshIndicator_(isRefreshing: _isRefreshing),
                ),
              ],
            ),
          ),
        ],
      ),
      Failure(:final errMsg) => scrollErrorWidget(
        controller: _controller.scrollController,
        errMsg: errMsg,
        onReload: () {
          _controller.userState.value = LoadingState<MemberInfoModel>.loading();
          _controller.getUserInfo();
        },
      ),
    };
  }

  Widget _buildHeader() {
    return SliverPinnedHeader(
      backgroundColor: colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [?_buildCount(), _buildSortBtn()],
        ),
      ),
    );
  }

  Widget? _buildCount() {
    final count = _controller.count;
    if (count != null) {
      return Text(
        tr('pages.video.member.view.text_20872a03', [count]),
        style: const TextStyle(fontSize: 13),
      );
    }
    return null;
  }

  Widget _buildSortBtn() {
    return TextButton.icon(
      style: Style.buttonStyle,
      onPressed: () => _controller
        ..lastAid = widget.videoDetailController.aid.toString()
        ..queryBySort(),
      icon: Icon(Icons.sort, size: 16, color: colorScheme.secondary),
      label: Text(
        _controller.order.label,
        style: TextStyle(fontSize: 13, color: colorScheme.secondary),
      ),
    );
  }

  Widget _buildVideoList(LoadingState<List<SpaceArchiveItem>?> loadingState) {
    return switch (loadingState) {
      Loading() => const SliverFixedExtentList(
        delegate: SliverSingleChildDelegate(
          count: 10,
          child: VideoCardHSkeleton(),
        ),
        itemExtent: 112,
      ),
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverMainAxisGroup(
                slivers: [
                  _buildHeader(),
                  SliverFixedExtentList.builder(
                    itemBuilder: (context, index) {
                      if (index == response.length - 1 && _controller.hasNext) {
                        _controller.onLoadMore();
                      }
                      final videoItem = response[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: VideoCardHMemberVideo(
                          videoItem: videoItem,
                          bvid: _bvid,
                          onTap: () {
                            if (!finishRoute(context)) return;
                            widget.ugcIntroController.onChangeEpisode(
                              BaseEpisodeItem(
                                bvid: videoItem.bvid,
                                cid: videoItem.cid,
                                cover: videoItem.cover,
                              ),
                            );
                          },
                        ),
                      );
                    },
                    itemCount: response.length,
                    itemExtent: 112,
                  ),
                ],
              )
            : HttpError(onReload: _controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  Widget _buildUserInfo(MemberInfoModel memberInfoModel) {
    return Padding(
      padding: const .only(left: 16, top: 10, right: 16, bottom: 3),
      child: Row(
        spacing: 10,
        children: [
          _buildAvatar(memberInfoModel.face!),
          Expanded(child: _buildInfo(memberInfoModel)),
        ],
      ),
    );
  }

  Column _buildInfo(MemberInfoModel memberInfoModel) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          GestureDetector(
            onTap: () => Utils.copyText(memberInfoModel.name ?? ''),
            child: Text(
              memberInfoModel.name ?? '',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color:
                    (memberInfoModel.vip?.status ?? -1) > 0 &&
                        memberInfoModel.vip?.type == 2
                    ? colorScheme.vipColor
                    : null,
              ),
            ),
          ),
          const SizedBox(width: 8),
          BiliUtils.levelPicture(
            memberInfoModel.level!,
            isSeniorMember: memberInfoModel.isSeniorMember == 1,
            height: 11,
          ),
        ],
      ),
      const SizedBox(height: 4),
      SignalBuilder(
        builder: (_) => Row(
          children: UserInfoType.values
              .map(
                (e) => _buildChildInfo(
                  type: e,
                  userStat: _controller.userStat,
                  memberInfoModel: memberInfoModel,
                ),
              )
              .expand((child) sync* {
                yield SizedBox(
                  height: 10,
                  width: 20,
                  child: VerticalDivider(width: 1, color: colorScheme.outline),
                );
                yield child;
              })
              .skip(1)
              .toList(),
        ),
      ),
      const SizedBox(height: 8),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: FilledButton.tonal(
              style: FilledButton.styleFrom(
                backgroundColor: memberInfoModel.isFollowed == true
                    ? colorScheme.onInverseSurface
                    : null,
                foregroundColor: memberInfoModel.isFollowed == true
                    ? colorScheme.outline
                    : null,
                padding: EdgeInsets.zero,
                tapTargetSize: .shrinkWrap,
                visualDensity: const VisualDensity(vertical: -2),
              ),
              onPressed: () {
                if (widget.mid == account.mid) {
                  nav.open(RouteId.editProfile);
                } else {
                  if (!account.isLogin) {
                    SmartDialog.showToast(
                      tr('pages.video.member.view.showtoast_14a2c5dc'),
                    );
                    return;
                  }
                  final owner = widget.mid;
                  editFollowing(
                    context: context,
                    mid: owner,
                    isFollow: memberInfoModel.isFollowed ?? false,
                    onChanged: (status) {
                      if (_controller.mid != owner ||
                          _controller.userState.peek().dataOrNull == null) {
                        return;
                      }
                      _controller
                        ..userState.value.data.isFollowed = status.followed
                        ..userState.notifyMutation();
                    },
                  );
                }
              },
              child: Text(
                widget.mid == account.mid
                    ? tr('pages.video.member.view.text_6e7ecbfd')
                    : memberInfoModel.isFollowed == true
                    ? tr('pages.video.member.view.text_9fe1d0c9')
                    : tr('pages.video.member.view.text_eb137dee'),
                maxLines: 1,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                padding: EdgeInsets.zero,
                tapTargetSize: .shrinkWrap,
                visualDensity: const VisualDensity(vertical: -2),
              ),
              onPressed: () => nav.space(widget.mid),
              child: Text(
                tr('pages.video.member.view.text_186d0afe'),
                maxLines: 1,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ),
        ],
      ),
    ],
  );

  Widget _buildChildInfo({
    required UserInfoType type,
    required Map userStat,
    required MemberInfoModel memberInfoModel,
  }) {
    dynamic num;
    VoidCallback? onTap;
    switch (type) {
      case UserInfoType.fan:
        num = userStat['follower'] != null
            ? NumUtils.numFormat(userStat['follower'])
            : '';
        onTap = () =>
            FansPage.toFansPage(mid: widget.mid, name: memberInfoModel.name);
      case UserInfoType.follow:
        num = userStat['following'] ?? '';
        onTap = () => FollowPage.toFollowPage(
          mid: widget.mid,
          name: memberInfoModel.name,
        );
      case UserInfoType.like:
        num = userStat['likes'] != null
            ? NumUtils.numFormat(userStat['likes'])
            : '';
    }
    return GestureDetector(
      onTap: onTap,
      child: Text(
        '$num${type.title}',
        style: TextStyle(fontSize: 14, color: colorScheme.outline),
      ),
    );
  }

  Widget _buildAvatar(String face) => GestureDetector(
    onTap: () => showGallery(imgList: [SourceModel(url: face)]),
    child: PendantAvatar(
      face,
      size: 70,
      mid: widget.mid,
    ),
  );
}
