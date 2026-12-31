import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_h.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/common/rank_type.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/pages/home/home_preview_scope.dart';
import 'package:pilinarafuture/pages/rank/controller.dart';
import 'package:pilinarafuture/pages/rank/zone/controller.dart';
import 'package:pilinarafuture/pages/rank/zone/widget/pgc_rank_item.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/grid.dart';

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
      ZoneController(rid: rank.rid, seasonType: rank.seasonType),
    );
    onDispose(widget.parent.panes.attach(rank, controller));
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return refreshIndicator(
      key: HomePreviewScope.of(context) ? null : controller.refreshKey,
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

  Widget _buildBody(LoadingState<List<dynamic>?> loadingState) {
    return switch (loadingState) {
      Loading() => gridSkeleton,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) {
                  final item = response[index];
                  if (item is HotVideoItemModel) {
                    return VideoCardH(
                      videoItem: item,
                      onRemove: () =>
                          controller.removeRows((row) => identical(row, item)),
                    );
                  }
                  return PgcRankItem(item: item);
                },
                itemCount: response.length,
              )
            : HttpError(onReload: controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: controller.onReload,
      ),
    };
  }
}
