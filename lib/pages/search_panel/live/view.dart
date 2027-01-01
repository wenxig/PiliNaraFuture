import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/skeleton/video_card_v.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/design/caption_grid.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';
import 'package:pilinarafuture/pages/search_panel/live/widgets/item.dart';
import 'package:pilinarafuture/pages/search_panel/view.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';

class SearchLivePanel
    extends
        CommonSearchPanel<
          SearchPanelController<SearchLiveData, SearchLiveItemModel>
        > {
  const SearchLivePanel({
    super.key,
    required super.session,
    super.create =
        SearchPanelController<SearchLiveData, SearchLiveItemModel>.new,
    required super.searchType,
  });

  @override
  State<SearchLivePanel> createState() => _SearchLivePanelState();
}

class _SearchLivePanelState
    extends
        CommonSearchPanelState<
          SearchLivePanel,
          SearchLiveData,
          SearchLiveItemModel,
          SearchPanelController<SearchLiveData, SearchLiveItemModel>
        > {
  CaptionGridDelegate get gridDelegate => CaptionGridDelegate(
    maxCrossAxisExtent: Grid.smallCardWidth,
    crossAxisSpacing: Style.cardSpace,
    mainAxisSpacing: Style.cardSpace,
    childAspectRatio: Style.aspectRatio,
    captionExtent: MediaQuery.textScalerOf(context).scale(80),
  );

  @override
  Widget buildList(List<SearchLiveItemModel> list) {
    return SliverPadding(
      padding: const .only(left: Style.safeSpace, right: Style.safeSpace),
      sliver: SliverGrid.builder(
        gridDelegate: gridDelegate,
        itemBuilder: (context, index) {
          if (index == list.length - 1) {
            controller.onLoadMore();
          }
          return LiveItem(liveItem: list[index]);
        },
        itemCount: list.length,
      ),
    );
  }

  @override
  Widget get buildLoading => SliverPadding(
    padding: const .only(left: Style.safeSpace, right: Style.safeSpace),
    sliver: SliverGrid(
      gridDelegate: gridDelegate,
      delegate: const SliverSingleChildDelegate(
        count: 10,
        child: VideoCardVSkeleton(),
      ),
    ),
  );
}
