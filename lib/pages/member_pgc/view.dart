import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/design/caption_grid.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/space/space/season.dart';
import 'package:pilinarafuture/models_new/space/space_archive/item.dart';
import 'package:pilinarafuture/pages/member_pgc/controller.dart';
import 'package:pilinarafuture/pages/member_pgc/widgets/pgc_card_v_member_pgc.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/results.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class MemberBangumi extends StatefulWidget {
  const MemberBangumi({
    super.key,
    this.seed,
    required this.mid,
  });

  final SpaceSeason? seed;
  final int mid;

  @override
  State<MemberBangumi> createState() => _MemberBangumiState();
}

class _MemberBangumiState extends State<MemberBangumi>
    with AutomaticKeepAliveClientMixin, ModelOwner {
  @override
  bool get wantKeepAlive => true;

  late final MemberBangumiCtr _controller;

  @override
  void initState() {
    super.initState();
    _controller = own(
      MemberBangumiCtr(
        seed: widget.seed,
        mid: widget.mid,
      ),
    );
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
              left: Style.safeSpace,
              right: Style.safeSpace,
              top: Style.safeSpace,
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

  CaptionGridDelegate get gridDelegate => CaptionGridDelegate(
    mainAxisSpacing: Style.cardSpace,
    crossAxisSpacing: Style.cardSpace,
    maxCrossAxisExtent: Grid.smallCardWidth * 0.6,
    childAspectRatio: 0.75,
    captionExtent: MediaQuery.textScalerOf(context).scale(52),
  );

  Widget _buildBody(LoadingState<List<SpaceArchiveItem>?> loadingState) =>
      resultsSliver(
        loadingState,
        onReload: _controller.onReload,
        loading: () => const SliverToBoxAdapter(),
        content: (response) => SliverGrid.builder(
          gridDelegate: gridDelegate,
          itemBuilder: (context, index) {
            if (index == response.length - 1) {
              _controller.onLoadMore();
            }
            return PgcCardVMemberPgc(response[index]);
          },
          itemCount: response.length,
        ),
      );
}
