import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/skeleton/msg_feed_top.dart';
import 'package:pilinarafuture/common/skeleton/video_card_v.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/design/caption_grid.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/common/live/live_search_type.dart';
import 'package:pilinarafuture/pages/live_search/child/controller.dart';
import 'package:pilinarafuture/pages/live_search/widgets/live_search_room.dart';
import 'package:pilinarafuture/pages/live_search/widgets/live_search_user.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/load_view.dart';

class LiveSearchChildPage extends StatefulWidget {
  const LiveSearchChildPage({
    super.key,
    required this.controller,
  });

  final LiveSearchChildController controller;

  @override
  State<LiveSearchChildPage> createState() => _LiveSearchChildPageState();
}

class _LiveSearchChildPageState extends State<LiveSearchChildPage>
    with AutomaticKeepAliveClientMixin {
  LiveSearchChildController get _controller => widget.controller;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    double padding = _controller.searchType == LiveSearchType.room ? 12 : 0;
    return refreshIndicator(
      onRefresh: _controller.onRefresh,
      child: CustomScrollView(
        controller: _controller.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: padding,
              left: padding,
              right: padding,
              bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
            ),
            sliver: LoadView.sliver(
              source: _controller.loadingState,
              builder: (_, state) => _buildBody(state),
            ),
          ),
        ],
      ),
    );
  }

  Widget get _buildLoading {
    return switch (_controller.searchType) {
      LiveSearchType.room => SliverGrid(
        gridDelegate: roomDelegate,
        delegate: const SliverSingleChildDelegate(
          count: 10,
          child: VideoCardVSkeleton(),
        ),
      ),
      LiveSearchType.user => SliverGrid(
        gridDelegate: userDelegate,
        delegate: const SliverSingleChildDelegate(
          count: 12,
          child: MsgFeedTopSkeleton(),
        ),
      ),
    };
  }

  CaptionGridDelegate get roomDelegate => CaptionGridDelegate(
    mainAxisSpacing: Style.cardSpace,
    crossAxisSpacing: Style.cardSpace,
    maxCrossAxisExtent: Grid.smallCardWidth,
    childAspectRatio: Style.aspectRatio,
    captionExtent: MediaQuery.textScalerOf(context).scale(60),
  );

  late final userDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
    maxCrossAxisExtent: Grid.smallCardWidth * 2,
    mainAxisExtent: 60,
  );

  Widget _buildBody(LoadingState<List?> loadingState) {
    return switch (loadingState) {
      Loading() => _buildLoading,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? Builder(
                builder: (context) {
                  return switch (_controller.searchType) {
                    LiveSearchType.room => SliverGrid.builder(
                      gridDelegate: roomDelegate,
                      itemBuilder: (context, index) {
                        if (index == response.length - 1) {
                          _controller.onLoadMore();
                        }
                        return LiveCardVSearch(
                          item: response[index],
                        );
                      },
                      itemCount: response.length,
                    ),
                    LiveSearchType.user => SliverGrid.builder(
                      gridDelegate: userDelegate,
                      itemBuilder: (context, index) {
                        if (index == response.length - 1) {
                          _controller.onLoadMore();
                        }
                        return LiveSearchUserItem(
                          item: response[index],
                        );
                      },
                      itemCount: response.length,
                    ),
                  };
                },
              )
            : HttpError(onReload: _controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  @override
  bool get wantKeepAlive => true;
}
