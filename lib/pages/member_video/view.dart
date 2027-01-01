import 'package:flutter/rendering.dart' show SliverConstraints;
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show ReloadScrollPhysics;
import 'package:pilinarafuture/common/widgets/sliver/sliver_floating_header.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/people/presentation/space_navigation.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/member/contribute_type.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';
import 'package:pilinarafuture/pages/common/fab_mixin.dart';
import 'package:pilinarafuture/pages/member_video/controller.dart';
import 'package:pilinarafuture/pages/member_video/widgets/member_video_filter_dialog.dart';
import 'package:pilinarafuture/pages/member_video/widgets/video_card_h_member_video.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class MemberVideo extends StatefulWidget {
  const MemberVideo({
    super.key,
    required this.type,
    this.navigation,
    this.username,
    this.fromViewAid,
    required this.mid,
    this.seasonId,
    this.seriesId,
    this.title,
    this.isSingle = false,
  });

  final ContributeType type;
  final SpaceNavigation? navigation;
  final String? username;
  final String? fromViewAid;
  final int mid;
  final int? seasonId;
  final int? seriesId;
  final String? title;
  final bool isSingle;

  @override
  State<MemberVideo> createState() => _MemberVideoState();
}

class _MemberVideoState extends State<MemberVideo>
    with
        AutomaticKeepAliveClientMixin,
        GridMixin,
        SingleTickerProviderStateMixin,
        BaseFabMixin,
        LazyFabMixin,
        ModelOwner {
  @override
  bool get wantKeepAlive => true;

  late final MemberVideoCtr _controller;

  SliverConstraints? _gridConstraints;

  Widget _trackGrid(Widget grid) => SliverLayoutBuilder(
    builder: (_, constraints) {
      _gridConstraints = constraints;
      return grid;
    },
  );

  void _jumpToIndex(int index) {
    if (_gridConstraints case final constraints? when index >= 0) {
      final layout = gridDelegate.getLayout(constraints);
      widget.navigation?.jumpInner(
        layout.getGeometryForChildIndex(index).scrollOffset,
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _controller = own(
      MemberVideoCtr(
        setInnerScroll: widget.navigation?.onlyInner,
        type: widget.type,
        mid: widget.mid,
        seasonId: widget.seasonId,
        seriesId: widget.seriesId,
        username: widget.username,
        fromViewAid: widget.fromViewAid,
        title: widget.title,
      ),
    );
  }

  Future<void> _loadPrevAndKeepPos() async {
    assert(_controller.hasPrev! && _controller.isLoadPrevious);
    final lastCount = _controller.loadingState.value.dataOrNull?.length;
    await _controller.queryData();
    if (mounted) {
      final newCount = _controller.loadingState.value.dataOrNull?.length;
      if (lastCount != null && newCount != null && newCount > lastCount) {
        _jumpToIndex(newCount - lastCount);
      }
    }
  }

  Future<void> _onRefresh() {
    if (_controller.isLoadPrevious) {
      return _loadPrevAndKeepPos();
    }
    return _controller.onRefresh();
  }

  @override
  Widget fabAnimWrapper({required Widget child}) {
    return NotificationListener<ScrollNotification>(
      onNotification: onNotification,
      child: child,
    );
  }

  @override
  bool onNotification(ScrollNotification notification) {
    if (notification is UserScrollNotification) {
      return super.onNotification(notification);
    }
    if (_controller.isLocating) {
      if (notification is ScrollEndNotification &&
          notification.metrics.pixels == 0) {
        if (_controller.hasPrev == true && !_controller.isLoading) {
          _controller
            ..isLoadPrevious = true
            ..refreshKey.currentState?.show();
        }
      }
      return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    Widget child = CustomScrollView(
      physics: ReloadScrollPhysics(controller: _controller),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(bottom: padding.bottom + 100),
          sliver: LoadView.sliver(
            source: _controller.loadingState,
            builder: (_, state) => _buildBody(theme, state),
          ),
        ),
      ],
    );
    if (_controller.isVideo && _controller.fromViewAid?.isNotEmpty == true) {
      child = ScaffoldLayout(
        body: fabAnimWrapper(child: child),
        fab: SignalBuilder(
          builder: (_) => !_controller.isLocating
              ? SlideTransition(
                  position: fabAnimation,
                  child: Padding(
                    padding: .only(
                      right: kFloatingActionButtonMargin,
                      bottom: kFloatingActionButtonMargin + padding.bottom,
                    ),
                    child: FloatingActionButton.extended(
                      onPressed: () {
                        final locatedIndex = _controller.indexOfFromViewAid();
                        if (locatedIndex < 0) {
                          _controller.locatePreviousVideo();
                        } else {
                          _controller.setIsLocating(true);
                          _jumpToIndex(locatedIndex);
                        }
                      },
                      label: Text(tr('pages.member_video.view.text_d30712a2')),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      );
    }
    return refreshIndicator(
      key: _controller.refreshKey,
      isClampingScrollPhysics: true,
      onRefresh: _onRefresh,
      child: NotificationListener<OverscrollNotification>(
        onNotification: (event) {
          if (event.depth == 0 &&
              event.overscroll > 0 &&
              event.dragDetails != null &&
              _controller.autoLoadPaused.value) {
            _controller.manualLoadMore();
          }
          return false;
        },
        child: child,
      ),
    );
  }

  @override
  Widget get gridSkeleton => SliverPadding(
    padding: widget.isSingle ? const EdgeInsets.only(top: 7) : EdgeInsets.zero,
    sliver: super.gridSkeleton,
  );

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<SpaceArchiveItem>?> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => gridSkeleton,
      Success() => SignalBuilder(
        builder: (_) {
          final list = _controller.filteredList;
          final mediaQuery = MediaQuery.sizeOf(context);
          // 过滤开启且未到底时，可见内容填不满当前页面就自动补载。
          // 尾项回调只在最后一项被构建时触发，填不满一屏时最后一项不会被构建，
          // 所以这里在列表构建后按视口尺寸单独调度。
          if (_controller.hasActiveFilter &&
              !_controller.isEnd &&
              widget.type != .season) {
            _controller.scheduleAutoLoadMore(
              viewportHeight: mediaQuery.height,
              crossAxisExtent: mediaQuery.width,
            );
          }
          if (list.isEmpty) {
            if (_controller.isEnd) {
              return _buildFilteredOutEnd(theme);
            }
            if (_controller.hasActiveFilter) {
              return _buildFilteredOutAutoLoading(theme);
            }
            return HttpError(onReload: _controller.onReload);
          }
          return SliverMainAxisGroup(
            slivers: [
              _buildHeader(theme),
              _trackGrid(
                SliverGrid.builder(
                  gridDelegate: gridDelegate,
                  itemBuilder: (context, index) {
                    if (index == list.length - 1) {
                      if (widget.type == .season) {
                        // 合集类型无分页，到底即结束
                      } else if (!_controller.hasActiveFilter) {
                        _controller.onLoadMore();
                      } else if (!_controller.autoLoadPaused.value) {
                        // 过滤开启时尾项触发手动加载（节流），加载后自动重新过滤
                        _controller.manualLoadMore();
                      }
                    }
                    return VideoCardHMemberVideo(
                      videoItem: list[index],
                      fromViewAid: _controller.fromViewAid,
                    );
                  },
                  itemCount: list.length,
                ),
              ),
              if (_controller.autoLoadPaused.value)
                SliverToBoxAdapter(child: _buildAutoLoadPaused(theme)),
            ],
          );
        },
      ),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  // 弹窗关闭后按当前视口尺寸重新过滤，不足一屏时自动补载
  void _applyFilterFromDialog() {
    if (!mounted) return;
    final size = MediaQuery.sizeOf(context);
    _controller.onFilterChanged(
      viewportHeight: size.height,
      crossAxisExtent: size.width,
    );
  }

  // 连续自动翻页达到上限后的暂停提示，手动上拉可继续
  Widget _buildAutoLoadPaused(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            tr('pages.member_video.view.text_3ace7634'),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: theme.colorScheme.outline),
          ),
          TextButton(
            onPressed: _controller.manualLoadMore,
            child: Text(tr('pagination.resume')),
          ),
        ],
      ),
    );
  }

  Widget _buildFilteredOutAutoLoading(ThemeData theme) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_controller.isAutoLoading.value)
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            const SizedBox(height: 12),
            Text(
              _controller.isAutoLoading.value
                  ? tr('pages.member_video.view.text_ed834ec6')
                  : tr('pages.member_video.view.text_38d46029'),
              style: TextStyle(fontSize: 13, color: theme.colorScheme.outline),
            ),
            if (!_controller.isAutoLoading.value) ...[
              const SizedBox(height: 10),
              FilledButton.tonal(
                onPressed: _applyFilterFromDialog,
                child: Text(tr('pagination.resume')),
              ),
              TextButton(
                onPressed: () => MemberVideoFilterDialog.show(
                  context,
                  _controller.filter,
                ).whenComplete(_applyFilterFromDialog),
                child: Text(tr('pages.member_video.view.text_ba1bfb5a')),
              ),
            ],
          ],
        ),
      ),
    );
  }

  // 已到列表末尾且无符合项
  Widget _buildFilteredOutEnd(ThemeData theme) {
    // 无过滤时 isEnd 且空 = 真空数据态，恢复原版「没有数据 + 重试」
    if (!_controller.hasActiveFilter) {
      return HttpError(onReload: _controller.onReload);
    }
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.filter_list_off,
              size: 48,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 12),
            Text(
              tr('pages.member_video.view.text_cbbea4cf'),
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => MemberVideoFilterDialog.show(
                context,
                _controller.filter,
              ).whenComplete(_applyFilterFromDialog),
              child: Text(tr('pages.member_video.view.text_ba1bfb5a')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return SliverFloatingHeaderWidget(
      backgroundColor: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 2.5, 8, 2.5),
        child: Row(
          children: [
            ?_buildCount(),
            ?_buildEpisodeBtn(theme),
            const Spacer(),
            _buildFilterBtn(theme),
            const SizedBox(width: 4),
            _buildSortBtn(theme),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterBtn(ThemeData theme) {
    // 依赖父级 订阅组件（filterActive/filteredList）重建，弹窗关闭后 onFilterChanged 会刷新列表
    return IconButton(
      tooltip: tr('pages.member_video.view.tooltip_b5f15473'),
      style: const ButtonStyle(
        padding: WidgetStatePropertyAll(EdgeInsets.zero),
      ),
      onPressed: () => MemberVideoFilterDialog.show(
        context,
        _controller.filter,
      ).whenComplete(_applyFilterFromDialog),
      icon: SignalBuilder(
        builder: (_) {
          final hasFilter = _controller.filterActive.value;
          return Icon(
            hasFilter ? Icons.filter_list : Icons.filter_list_off,
            size: 18,
            color: hasFilter
                ? theme.colorScheme.primary
                : theme.colorScheme.secondary,
          );
        },
      ),
    );
  }

  Widget? _buildCount() {
    final count = _controller.count;
    if (count != null) {
      return Text(
        tr('pages.member_video.view.text_20872a03', [count]),
        style: const TextStyle(fontSize: 13),
      );
    }
    return null;
  }

  Widget? _buildEpisodeBtn(ThemeData theme) {
    final episodicButton = _controller.episodicButton;
    if (episodicButton?.uri?.isNotEmpty ?? false) {
      return Padding(
        padding: EdgeInsets.only(left: _controller.count != null ? 6 : 0),
        child: TextButton.icon(
          style: Style.buttonStyle,
          onPressed: _controller.toViewPlayAll,
          icon: Icon(
            Icons.play_circle_outline_rounded,
            size: 16,
            color: theme.colorScheme.secondary,
          ),
          label: Text(
            episodicButton?.text ?? tr('pages.member_video.view.text_6e6523fc'),
            style: TextStyle(fontSize: 13, color: theme.colorScheme.secondary),
          ),
        ),
      );
    }
    return null;
  }

  Widget _buildSortBtn(ThemeData theme) {
    return TextButton.icon(
      style: Style.buttonStyle,
      onPressed: _controller.queryBySort,
      icon: Icon(Icons.sort, size: 16, color: theme.colorScheme.secondary),
      label: Text(
        _controller.isVideo ? _controller.order.label : _controller.sort.label,
        style: TextStyle(fontSize: 13, color: theme.colorScheme.secondary),
      ),
    );
  }
}
