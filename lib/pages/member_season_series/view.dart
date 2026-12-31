import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/common/member/contribute_type.dart';
import 'package:pilinarafuture/models_new/space/space_season_series/season.dart'
    show SpaceSsModel;
import 'package:pilinarafuture/pages/member_season_series/controller.dart';
import 'package:pilinarafuture/pages/member_season_series/widget/season_series_card.dart';
import 'package:pilinarafuture/pages/member_video/view.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/grid.dart';

class SeasonSeriesPage extends StatefulWidget {
  const SeasonSeriesPage({
    super.key,
    required this.mid,
    this.username,
  });

  final int mid;
  final String? username;

  @override
  State<SeasonSeriesPage> createState() => _SeasonSeriesPageState();
}

class _SeasonSeriesPageState extends State<SeasonSeriesPage>
    with AutomaticKeepAliveClientMixin, GridMixin, ModelOwner {
  late final SeasonSeriesController _controller;

  @override
  void initState() {
    super.initState();
    _controller = own(SeasonSeriesController(widget.mid));
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return CustomScrollView(
      physics: platformAlwaysClampingPhysics,
      slivers: [
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
          ),
          sliver: SignalBuilder(
            builder: (_) => _buildBody(_controller.loadingState.value),
          ),
        ),
      ],
    );
  }

  Widget _buildBody(LoadingState<List<SpaceSsModel>?> loadingState) {
    return switch (loadingState) {
      Loading() => gridSkeleton,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    _controller.onLoadMore();
                  }
                  SpaceSsModel item = response[index];
                  return SeasonSeriesCard(
                    item: item,
                    onTap: () {
                      final meta = item.meta;
                      if (meta == null ||
                          meta.seasonId == null && meta.seriesId == null) {
                        return;
                      }
                      final isSeason = meta.seasonId != null;
                      openPage<void>(
                        context,
                        (_) => SimpleScaffold(
                          appBar: AppBar(title: Text(meta.name ?? '')),
                          body: ViewSafeArea(
                            child: MemberVideo(
                              type: isSeason
                                  ? ContributeType.season
                                  : ContributeType.series,
                              username: widget.username,
                              mid: widget.mid,
                              seasonId: meta.seasonId,
                              seriesId: isSeason ? null : meta.seriesId,
                              title: meta.name,
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
                itemCount: response.length,
              )
            : HttpError(onReload: _controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }
}
