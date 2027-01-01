import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/collection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/space/space_cheese/item.dart';
import 'package:pilinarafuture/pages/fav/cheese/controller.dart';
import 'package:pilinarafuture/pages/member_cheese/widgets/item.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/results.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class FavCheesePage extends StatefulWidget {
  const FavCheesePage({super.key, required this.onAttach});
  final VoidCallback Function(ScrollController) onAttach;

  @override
  State<FavCheesePage> createState() => _FavCheesePageState();
}

class _FavCheesePageState extends State<FavCheesePage>
    with AutomaticKeepAliveClientMixin, GridMixin, ModelOwner {
  late final FavCheeseController _controller = own(FavCheeseController());

  @override
  void initState() {
    super.initState();
    onDispose(widget.onAttach(_controller.scrollController));
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ThemeData theme = Theme.of(context);
    return refreshIndicator(
      onRefresh: _controller.onRefresh,
      child: CustomScrollView(
        controller: _controller.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: 7,
              bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
            ),
            sliver: SignalBuilder(
              builder: (_) => _buildBody(theme, _controller.loadingState.value),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<SpaceCheeseItem>?> loadingState,
  ) => resultsSliver(
    loadingState,
    onReload: _controller.onReload,
    loading: () => gridSkeleton,
    content: (response) => SliverGrid.builder(
      gridDelegate: gridDelegate,
      itemBuilder: (context, index) {
        if (index == response.length - 1) {
          _controller.onLoadMore();
        }
        final item = response[index];
        return MemberCheeseItem(
          item: item,
          onRemove: () => showConfirmDialog(
            context: context,
            title: Text(tr('pages.fav.cheese.view.text_c86ee89d')),
            onConfirm: () => removeFavorite(_controller, item),
          ),
        );
      },
      itemCount: response.length,
    ),
  );
}
