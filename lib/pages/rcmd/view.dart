import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/skeleton.dart';
import 'package:pilinarafuture/common/skeleton/video_card_v.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_v.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/model_rec_video_item.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/pages/home/home_preview_scope.dart';
import 'package:pilinarafuture/pages/rcmd/controller.dart';
import 'package:pilinarafuture/pages/rcmd/grid_layout.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/results.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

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
      cardWidth: Pref.recommendCardWidth,
      textScaler: MediaQuery.textScalerOf(context),
    );
    final child = Container(
      clipBehavior: .hardEdge,
      margin: RcmdGridLayout.margin,
      decoration: const BoxDecoration(borderRadius: Style.mdRadius),
      child: refreshIndicator(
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
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (PlatformUtils.isDesktop && Pref.showRefreshFAB) {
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
    final count = rows.length + (marker == null ? 0 : 1);
    return SliverGrid.builder(
      gridDelegate: gridDelegate,
      itemCount: count,
      itemBuilder: (context, index) {
        if (index == count - 1 && Pref.rcmdLoadLimit == 0) {
          controller.onLoadMore();
        }
        if (index == marker) return _divider(colors);
        final item = rows[marker != null && index > marker ? index - 1 : index];
        return VideoCardV(
          key: ObjectKey(item),
          videoItem: item,
          onRemove: () => controller.removeRecommendation(item),
        );
      },
    );
  }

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
