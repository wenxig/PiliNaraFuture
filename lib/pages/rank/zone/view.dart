import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/video_card/video_card_h.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/discovery/domain/pages.dart';
import 'package:pilinarafuture/features/shell/presentation/home_panes.dart';
import 'package:pilinarafuture/models/common/rank_type.dart';
import 'package:pilinarafuture/pages/rank/controller.dart';
import 'package:pilinarafuture/pages/rank/zone/controller.dart';
import 'package:pilinarafuture/pages/rank/zone/widget/pgc_rank_item.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/refresh.dart';
import 'package:pilinarafuture/presentation/results.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class ZonePage extends StatefulWidget {
  const ZonePage({super.key, required this.rank, required this.parent});
  final RankType rank;
  final RankController parent;

  @override
  State<ZonePage> createState() => _ZonePageState();
}

class _ZonePageState extends State<ZonePage>
    with AutomaticKeepAliveClientMixin, GridMixin, ModelOwner {
  late final ZoneController controller;

  @override
  void initState() {
    super.initState();
    final rank = widget.rank;
    controller = own(
      ZoneController(rank),
    );
    onDispose(widget.parent.panes.attach(rank, controller));
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return AppRefresh(
      key: HomePanes.previewOf(context) ? null : controller.refreshKey,
      onRefresh: controller.onRefresh,
      child: CustomScrollView(
        controller: controller.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.only(top: 7, bottom: 100),
            sliver: SignalBuilder(
              builder: (_) => _buildBody(controller.loadingState.value),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(LoadingState<List<RankEntry>?> loadingState) =>
      resultsSliver(
        loadingState,
        onReload: controller.onReload,
        loading: () => gridSkeleton,
        content: (response) => SliverGrid.builder(
          gridDelegate: gridDelegate,
          itemBuilder: (context, index) => switch (response[index]) {
            final RankedVideo video => VideoCardH(
              videoItem: video.item,
              onRemove: () => controller.removeRow(video),
            ),
            RankedSeries(:final item) => PgcRankItem(item: item),
          },
          itemCount: response.length,
        ),
      );
}
