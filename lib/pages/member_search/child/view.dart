import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/search/presentation/results_sliver.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/dynamic_panel.dart';
import 'package:pilinarafuture/pages/member_search/child/controller.dart';
import 'package:pilinarafuture/pages/member_search/child/widgets/search_archive_grpc.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/refresh.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/waterfall.dart';

class MemberSearchChildPage extends StatefulWidget {
  const MemberSearchChildPage({
    super.key,
    required this.controller,
  });

  final MemberSearchSection<Object, Object> controller;

  @override
  State<MemberSearchChildPage> createState() => _MemberSearchChildPageState();
}

class _MemberSearchChildPageState extends State<MemberSearchChildPage>
    with AutomaticKeepAliveClientMixin, DynMixin, GridMixin {
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final model = widget.controller;
    return AppRefresh(
      onRefresh: model.onRefresh,
      child: CustomScrollView(
        controller: model.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: model is MemberArchiveResults ? 7 : 0,
              bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
            ),
            sliver: switch (model) {
              MemberArchiveResults() => searchResultsSliver(
                model: model,
                loading: () => gridSkeleton,
                rows: (count, row) => SliverGrid.builder(
                  gridDelegate: gridDelegate,
                  itemCount: count,
                  itemBuilder: (_, index) =>
                      SearchArchiveGrpc(item: row(index)),
                ),
              ),
              MemberDynamicResults() => buildPage(
                searchResultsSliver(
                  model: model,
                  loading: () => dynSkeleton,
                  rows: (count, row) {
                    Widget item(BuildContext context, int index) =>
                        DynamicPanel(item: row(index));
                    return prefs.read(K.dynamicsWaterfallFlow)
                        ? SliverMasonryGrid(
                            crossAxisSpacing: 4,
                            gridDelegate: dynGridDelegate,
                            delegate: SliverChildBuilderDelegate(
                              item,
                              childCount: count,
                            ),
                          )
                        : SliverList.builder(
                            itemBuilder: item,
                            itemCount: count,
                          );
                  },
                ),
              ),
            },
          ),
        ],
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;
}
