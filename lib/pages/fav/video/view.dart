import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';
import 'package:pilinarafuture/pages/fav/video/controller.dart';
import 'package:pilinarafuture/pages/fav/video/widgets/item.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/results.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/utils.dart';

class FavVideoPage extends StatefulWidget {
  const FavVideoPage({super.key, required this.controller});
  final FavController controller;

  @override
  State<FavVideoPage> createState() => _FavVideoPageState();
}

class _FavVideoPageState extends State<FavVideoPage>
    with AutomaticKeepAliveClientMixin, GridMixin {
  FavController get _favController => widget.controller;

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return refreshIndicator(
      onRefresh: _favController.onRefresh,
      child: CustomScrollView(
        controller: _favController.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: 7,
              bottom: 100 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            sliver: SignalBuilder(
              builder: (_) => _buildBody(_favController.loadingState.value),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(LoadingState<List<FavFolderInfo>?> loadingState) =>
      resultsSliver(
        loadingState,
        onReload: _favController.onReload,
        loading: () => gridSkeleton,
        content: (response) => SliverGrid.builder(
          gridDelegate: gridDelegate,
          itemBuilder: (BuildContext context, int index) {
            if (index == response.length - 1) {
              _favController.onLoadMore();
            }
            final item = response[index];
            String heroTag = Utils.makeHeroTag(item.fid);
            return FavVideoItem(
              heroTag: heroTag,
              item: item,
              onTap: () async {
                final res = await nav.open(
                  RouteId.favDetail,
                  arguments: item,
                  parameters: {
                    'heroTag': heroTag,
                    'mediaId': item.id.toString(),
                  },
                );
                if (res == true) {
                  _favController.removeRows((row) => row.id == item.id);
                }
              },
            );
          },
          itemCount: response.length,
        ),
      );
}
