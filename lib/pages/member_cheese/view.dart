import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/space/space_cheese/item.dart';
import 'package:pilinarafuture/pages/member_cheese/controller.dart';
import 'package:pilinarafuture/pages/member_cheese/widgets/item.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/results.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class MemberCheese extends StatefulWidget {
  const MemberCheese({
    super.key,

    required this.mid,
  });

  final int mid;

  @override
  State<MemberCheese> createState() => _MemberCheeseState();
}

class _MemberCheeseState extends State<MemberCheese>
    with AutomaticKeepAliveClientMixin, GridMixin, ModelOwner {
  late final MemberCheeseController _controller;

  @override
  void initState() {
    super.initState();
    _controller = own(MemberCheeseController(widget.mid));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return refreshIndicator(
      isClampingScrollPhysics: true,
      onRefresh: _controller.onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(
              top: 7,
              bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
            ),
            sliver: SignalBuilder(
              builder: (_) => _buildBody(_controller.loadingState.value),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool get wantKeepAlive => true;

  Widget _buildBody(LoadingState<List<SpaceCheeseItem>?> loadingState) =>
      resultsSliver(
        loadingState,
        onReload: _controller.onReload,
        loading: () => gridSkeleton,
        content: (response) => SliverGrid.builder(
          gridDelegate: gridDelegate,
          itemBuilder: (context, index) {
            if (index == response.length - 1) {
              _controller.onLoadMore();
            }
            return MemberCheeseItem(item: response[index]);
          },
          itemCount: response.length,
        ),
      );
}
