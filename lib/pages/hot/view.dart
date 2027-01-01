import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_h.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/home_tab_type.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/pages/home/home_preview_scope.dart';
import 'package:pilinarafuture/pages/hot/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/grid.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class HotPage extends StatefulWidget {
  const HotPage({super.key, this.create});
  final HotController Function()? create;

  @override
  State<HotPage> createState() => _HotPageState();
}

class _HotPageState extends State<HotPage>
    with AutomaticKeepAliveClientMixin, GridMixin, ModelOwner {
  late final HotController controller = own(
    widget.create?.call() ?? HotController(),
  );
  bool _loadMoreScheduled = false;
  bool _hasConsumedScrollReset = false;

  @override
  void initState() {
    super.initState();
    final home = context.maybeReadFeature<HomeController>();
    if (home != null) {
      onDispose(home.panes.attach(.hot, controller));
    }
  }

  @override
  bool get wantKeepAlive => true;

  void _scheduleLoadMore() {
    if (_loadMoreScheduled ||
        controller.isLoading ||
        controller.isEnd ||
        controller.hitAutoLoadCap) {
      return;
    }
    _loadMoreScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadMoreScheduled = false;
      if (!mounted ||
          controller.disposed ||
          controller.isLoading ||
          controller.isEnd ||
          controller.hitAutoLoadCap) {
        return;
      }
      controller.onLoadMore();
    });
  }

  Widget _buildEntranceItem({
    required String iconUrl,
    required String title,
    required VoidCallback onTap,
  }) {
    return PressTarget(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        spacing: 4,
        mainAxisSize: MainAxisSize.min,
        children: [
          NetworkImgLayer(width: 35, height: 35, type: .emote, src: iconUrl),
          Text(title, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return refreshIndicator(
      key: HomePreviewScope.of(context) ? null : controller.refreshKey,
      onRefresh: controller.onRefresh,
      child: NotificationListener<ScrollNotification>(
        onNotification: (notification) {
          if (notification is ScrollStartNotification ||
              notification is ScrollEndNotification) {
            _hasConsumedScrollReset = false;
          } else if (notification is ScrollUpdateNotification &&
              (notification.scrollDelta ?? 0) > 0 &&
              notification.metrics.maxScrollExtent > 0 &&
              notification.metrics.pixels > 0) {
            final nearBottom = notification.metrics.extentAfter <= 200;
            if (!_hasConsumedScrollReset) {
              if (controller.onUserScroll(nearBottom: nearBottom)) {
                _hasConsumedScrollReset = true;
              } else if (notification.dragDetails == null) {
                // 惯性滑行期间遇到加载中则直接消费本次会话，避免惯性尾段在加载结束后自动续跑新一轮
                _hasConsumedScrollReset = true;
              }
            } else if (nearBottom &&
                !controller.isLoading &&
                !controller.isEnd &&
                !controller.hitAutoLoadCap) {
              controller.onLoadMore();
            }
          }
          return false;
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          controller: controller.scrollController,
          slivers: [
            if (Pref.showHotRcmd)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const .only(left: 12, top: 12, right: 12),
                  child: Row(
                    mainAxisAlignment: .spaceEvenly,
                    children: [
                      _buildEntranceItem(
                        iconUrl: 'https://i0.hdslb.com/bfs/archive/a3f11218aaf4521b4967db2ae164ecd3052586b9.png',
                        title: tr('pages.hot.view.title_1ee95aa9'),
                        onTap: () {
                          final home = context
                              .maybeReadFeature<HomeController>();
                          if (home?.select(HomeTabType.rank) != true) {
                            nav.open(RouteId.rank);
                          }
                        },
                      ),
                      _buildEntranceItem(
                        iconUrl: 'https://i0.hdslb.com/bfs/archive/552ebe8c4794aeef30ebd1568b59ad35f15e21ad.png',
                        title: tr('pages.hot.view.title_f0de070a'),
                        onTap: () => nav.open(RouteId.popularSeries),
                      ),
                      _buildEntranceItem(
                        iconUrl: 'https://i0.hdslb.com/bfs/archive/3693ec9335b78ca57353ac0734f36a46f3d179a9.png',
                        title: tr('pages.hot.view.title_ecf9a0a8'),
                        onTap: () => nav.open(RouteId.popularPrecious),
                      ),
                    ],
                  ),
                ),
              ),
            SliverPadding(
              padding: const EdgeInsets.only(top: 7, bottom: 100),
              sliver: SignalBuilder(
                builder: (_) =>
                    _buildBody(context, controller.loadingState.value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    LoadingState<List<HotVideoItemModel>?> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => gridSkeleton,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? _buildGridWithFooter(context, response)
            : controller.hasFilteredOut
            ? _buildFilteredOut(context)
            : HttpError(onReload: controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: controller.onReload,
      ),
    };
  }

  Widget _buildGridWithFooter(
    BuildContext context,
    List<HotVideoItemModel> response,
  ) {
    final grid = SliverGrid.builder(
      gridDelegate: gridDelegate,
      itemBuilder: (context, index) {
        if (index == response.length - 1 && !controller.hitAutoLoadCap) {
          _scheduleLoadMore();
        }
        final item = response[index];
        return VideoCardH(
          videoItem: item,
          onRemove: () => controller.removeItem(item),
        );
      },
      itemCount: response.length,
    );
    final showFooter =
        !controller.isEnd &&
        (controller.hitAutoLoadCap ||
            (controller.hasActiveFilter && response.length <= 5));
    if (!showFooter) return grid;
    return SliverMainAxisGroup(
      slivers: [
        grid,
        _buildInlineFooter(context),
      ],
    );
  }

  Widget _buildFilteredOut(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: SignalBuilder(
            builder: (_) {
              final loadingMore = controller.isLoadingMore.value;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.filter_list_off,
                    size: 48,
                    color: colorScheme.outline,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    tr('sync.hotFiltered'),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    controller.isEnd
                        ? tr('sync.hotEnd')
                        : tr('sync.hotContinue'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      color: colorScheme.outline,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (!controller.isEnd) ...[
                    FilledButton.tonalIcon(
                      onPressed: loadingMore
                          ? null
                          : controller.onManualLoadMore,
                      icon: loadingMore
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(
                              Icons.keyboard_double_arrow_down,
                              size: 18,
                            ),
                      label: Text(
                        loadingMore
                            ? tr('plugin.pl_player.view.view.text_9dc0825f')
                            : tr('pagination.resume'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr('sync.hotPause'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.outline,
                      ),
                    ),
                  ] else
                    FilledButton.tonalIcon(
                      onPressed: controller.onReload,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('重新加载'),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildInlineFooter(BuildContext context) {
    final colorScheme = ColorScheme.of(context);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SignalBuilder(
            builder: (_) {
              final loadingMore = controller.isLoadingMore.value;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: loadingMore ? null : controller.onManualLoadMore,
                    icon: loadingMore
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.keyboard_double_arrow_down,
                            size: 18,
                          ),
                    label: Text(
                      loadingMore
                          ? tr('plugin.pl_player.view.view.text_9dc0825f')
                          : tr('pagination.resume'),
                    ),
                  ),
                  if (controller.hitAutoLoadCap && !loadingMore) ...[
                    const SizedBox(height: 6),
                    Text(
                      tr('sync.hotRate'),
                      style: TextStyle(
                        fontSize: 11,
                        color: colorScheme.outline,
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
