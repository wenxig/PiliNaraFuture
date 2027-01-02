import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/skeleton.dart';
import 'package:pilinarafuture/common/skeleton/video_card_v.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_v.dart';
import 'package:pilinarafuture/design/motion/grid.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/pages/home/home_preview_scope.dart';
import 'package:pilinarafuture/pages/rcmd/controller.dart';
import 'package:pilinarafuture/pages/rcmd/grid_layout.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/refresh.dart';
import 'package:pilinarafuture/presentation/results.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/recommendations.dart';
import 'package:pilinarafuture/settings/settings.dart';

class RcmdPage extends StatefulWidget {
  const RcmdPage({super.key});

  @override
  State<RcmdPage> createState() => _RcmdPageState();
}

class _RcmdPageState extends State<RcmdPage>
    with AutomaticKeepAliveClientMixin, ModelOwner {
  late final controller = own(RcmdController());

  @override
  void initState() {
    super.initState();
    final home = context.maybeReadFeature<HomeController>();
    if (home != null) {
      onDispose(home.panes.attach(.rcmd, controller));
    }
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final colorScheme = ColorScheme.of(context);
    final gridDelegate = RcmdGridLayout.delegate(
      cardWidth: prefs.read(K.recommendCardWidth),
      textScaler: MediaQuery.textScalerOf(context),
    );
    final child = Container(
      clipBehavior: .hardEdge,
      margin: RcmdGridLayout.margin,
      decoration: const BoxDecoration(borderRadius: Style.mdRadius),
      child: AppRefresh(
        key: HomePreviewScope.of(context) ? null : controller.refreshKey,
        onRefresh: controller.onRefresh,
        child: CustomScrollView(
          controller: controller.scrollController,
          physics: const AutoScrollPhysics(
            parent: AlwaysScrollableScrollPhysics(),
          ),
          slivers: [
            SliverPadding(
              padding: const .only(top: Style.cardSpace, bottom: 100),
              sliver: SignalBuilder(
                builder: (_) => resultsSliver(
                  controller.loadingState.value,
                  onReload: controller.onReload,
                  loading: () => _skeleton(gridDelegate),
                  content: (rows) => _grid(colorScheme, gridDelegate, rows),
                  empty: () => controller.paused
                      ? SliverFillRemaining(
                          hasScrollBody: false,
                          child: _resume(),
                        )
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (PlatformUtils.isDesktop && prefs.read(K.showRefreshFAB)) {
      return ScaffoldLayout(
        body: child,
        fab: Padding(
          padding: const .only(
            right: kFloatingActionButtonMargin,
            bottom: 80 + kFloatingActionButtonMargin,
          ),
          child: FloatingActionButton(
            tooltip: tr('pages.rcmd.view.tooltip_aee88743'),
            onPressed: controller.toTopAndRefresh,
            backgroundColor: colorScheme.secondaryContainer,
            foregroundColor: colorScheme.onSecondaryContainer,
            child: const Icon(Icons.refresh),
          ),
        ),
      );
    }
    return child;
  }

  Widget _grid(
    ColorScheme colors,
    SliverGridDelegate gridDelegate,
    List<BaseRcmdVideoItemModel> rows,
  ) {
    final marker = controller.lastRefreshAt;
    final grid = ReflowGrid<BaseRcmdVideoItemModel?>(
      items: marker == null
          ? rows
          : (List<BaseRcmdVideoItemModel?>.of(rows)..insert(marker, null)),
      gridDelegate: gridDelegate,
      onEnd: controller.paused ? null : _queueMore,
      itemBuilder: (_, item, tileWidth) => item == null
          ? _divider(colors)
          : VideoCardV(
              videoItem: item,
              tileWidth: tileWidth,
              onRemove: () => controller.removeRecommendation(item),
            ),
    );
    if (!controller.paused) return grid;
    return SliverMainAxisGroup(
      slivers: [
        grid,
        SliverToBoxAdapter(child: _resume()),
      ],
    );
  }

  bool _queued = false;
  void _queueMore() {
    if (_queued) return;
    _queued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _queued = false;
      if (!mounted ||
          controller.disposed ||
          controller.paused ||
          controller.isLoading) {
        return;
      }
      final positions = controller.scrollController.positions;
      if (positions.length != 1) return;
      final pos = positions.single;
      if (prefs.rcmdLoadLimit == 0 ||
          pos.hasContentDimensions && pos.maxScrollExtent <= 0) {
        controller.onLoadMore();
      }
    });
  }

  Widget _resume() => Center(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tr('discovery.noNew')),
          const SizedBox(height: 8),
          SignalBuilder(
            builder: (_) => FilledButton.tonal(
              onPressed: controller.continuing.value ? null : controller.resume,
              child: Text(tr('pagination.resume')),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _divider(ColorScheme colors) => PressTarget(
    onTap: () => controller
      ..animateToTop()
      ..onRefresh(),
    child: Card(
      shape: VideoCardV.shape,
      child: Container(
        alignment: Alignment.center,
        padding: const .symmetric(horizontal: 10),
        child: Text(
          tr('pages.rcmd.view.text_9db7b767'),
          textAlign: .center,
          style: TextStyle(color: colors.onSurfaceVariant),
        ),
      ),
    ),
  );

  Widget _skeleton(SliverGridDelegate gridDelegate) => SkeletonScope(
    child: SliverGrid(
      gridDelegate: gridDelegate,
      delegate: const SliverSingleChildDelegate(
        count: 10,
        child: VideoCardVSkeleton(borderRadius: VideoCardV.coverRadius),
      ),
    ),
  );
}
