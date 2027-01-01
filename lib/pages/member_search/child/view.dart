import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/common/member/search_type.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/dynamic_panel.dart';
import 'package:pilinarafuture/pages/member_search/child/controller.dart';
import 'package:pilinarafuture/pages/member_search/child/widgets/search_archive_grpc.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/waterfall.dart';

class MemberSearchChildPage extends StatefulWidget {
  const MemberSearchChildPage({
    super.key,
    required this.controller,
  });

  final MemberSearchChildController controller;

  @override
  State<MemberSearchChildPage> createState() => _MemberSearchChildPageState();
}

class _MemberSearchChildPageState extends State<MemberSearchChildPage>
    with AutomaticKeepAliveClientMixin, DynMixin, GridMixin {
  MemberSearchChildController get _controller => widget.controller;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return refreshIndicator(
      onRefresh: _controller.onRefresh,
      child: CustomScrollView(
        controller: _controller.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: _controller.searchType == MemberSearchType.archive ? 7 : 0,
              bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
            ),
            sliver: switch (_controller.searchType) {
              MemberSearchType.archive => LoadView.sliver(
                source: _controller.loadingState,
                builder: (_, state) => _buildBody(state),
              ),
              MemberSearchType.dynamic => buildPage(
                LoadView.sliver(
                  source: _controller.loadingState,
                  builder: (_, state) => _buildBody(state),
                ),
              ),
            },
          ),
        ],
      ),
    );
  }

  Widget get _buildLoading {
    return switch (_controller.searchType) {
      MemberSearchType.archive => gridSkeleton,
      MemberSearchType.dynamic => dynSkeleton,
    };
  }

  Widget _buildBody(LoadingState<List?> loadingState) {
    return switch (loadingState) {
      Loading() => _buildLoading,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? switch (_controller.searchType) {
                MemberSearchType.archive => SliverGrid.builder(
                  gridDelegate: gridDelegate,
                  itemBuilder: (context, index) {
                    if (index == response.length - 1) {
                      _controller.onLoadMore();
                    }
                    return SearchArchiveGrpc(item: response[index]);
                  },
                  itemCount: response.length,
                ),
                MemberSearchType.dynamic =>
                  Pref.dynamicsWaterfallFlow
                      ? SliverMasonryGrid(
                          crossAxisSpacing: 4,
                          gridDelegate: dynGridDelegate,
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => _itemBuilder(response, index),
                            childCount: response.length,
                          ),
                        )
                      : SliverList.builder(
                          itemBuilder: (context, index) =>
                              _itemBuilder(response, index),
                          itemCount: response.length,
                        ),
              }
            : HttpError(onReload: _controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  Widget _itemBuilder(List list, int index) {
    if (index == list.length - 1) {
      _controller.onLoadMore();
    }
    return DynamicPanel(item: list[index]);
  }

  @override
  bool get wantKeepAlive => true;
}
