import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/skeleton/msg_feed_top.dart';
import 'package:pilinarafuture/common/skeleton/video_card_v.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/design/caption_grid.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/features/search/presentation/results_sliver.dart';
import 'package:pilinarafuture/pages/live_search/child/controller.dart';
import 'package:pilinarafuture/pages/live_search/widgets/live_search_room.dart';
import 'package:pilinarafuture/pages/live_search/widgets/live_search_user.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/refresh.dart';

class LiveSearchChildPage extends StatefulWidget {
  const LiveSearchChildPage({
    super.key,
    required this.controller,
  });

  final LiveSearchSection<Object> controller;

  @override
  State<LiveSearchChildPage> createState() => _LiveSearchChildPageState();
}

class _LiveSearchChildPageState extends State<LiveSearchChildPage>
    with AutomaticKeepAliveClientMixin {
  @override
  Widget build(BuildContext context) {
    super.build(context);
    final model = widget.controller;
    double padding = model is LiveRoomResults ? 12 : 0;
    return AppRefresh(
      onRefresh: model.onRefresh,
      child: CustomScrollView(
        controller: model.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: padding,
              left: padding,
              right: padding,
              bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
            ),
            sliver: switch (model) {
              LiveRoomResults() => searchResultsSliver(
                model: model,
                loading: () => SliverGrid(
                  gridDelegate: roomDelegate,
                  delegate: const SliverSingleChildDelegate(
                    count: 10,
                    child: VideoCardVSkeleton(),
                  ),
                ),
                rows: (count, row) => SliverGrid.builder(
                  gridDelegate: roomDelegate,
                  itemCount: count,
                  itemBuilder: (_, index) => LiveCardVSearch(item: row(index)),
                ),
              ),
              LiveUserResults() => searchResultsSliver(
                model: model,
                loading: () => SliverGrid(
                  gridDelegate: userDelegate,
                  delegate: const SliverSingleChildDelegate(
                    count: 12,
                    child: MsgFeedTopSkeleton(),
                  ),
                ),
                rows: (count, row) => SliverGrid.builder(
                  gridDelegate: userDelegate,
                  itemCount: count,
                  itemBuilder: (_, index) =>
                      LiveSearchUserItem(item: row(index)),
                ),
              ),
            },
          ),
        ],
      ),
    );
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

  @override
  bool get wantKeepAlive => true;
}
