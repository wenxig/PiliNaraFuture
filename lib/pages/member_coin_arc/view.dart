import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/video_card_v.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/member/coin_like_arc/item.dart';
import 'package:pilinarafuture/pages/member_coin_arc/controller.dart';
import 'package:pilinarafuture/pages/member_coin_arc/widgets/item.dart';
import 'package:pilinarafuture/utils/grid.dart';
import 'package:pilinarafuture/utils/utils.dart';

class MemberArcPage extends StatefulWidget {
  const MemberArcPage({
    super.key,
    required this.mid,
    required this.type,
    this.name,
  });

  final MemberArcType type;
  final dynamic mid;
  final String? name;

  @override
  State<MemberArcPage> createState() => _MemberArcPageState();
}

class _MemberArcPageState extends State<MemberArcPage> {
  late final mid = activeAccounts.main.mid;
  late final MemberArcController _ctr;

  @override
  void initState() {
    super.initState();
    _ctr = Get.put(
      MemberArcController(mid: widget.mid, type: widget.type),
      tag: Utils.makeHeroTag(widget.mid),
    );
  }

  @override
  Widget build(BuildContext context) {
    final padding = MediaQuery.viewPaddingOf(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(
          tr('pages.member_coin_arc.view.text_308e50ed', [
            widget.mid == mid
                ? tr('pages.member_coin_arc.view.argument_b70bb4ac')
                : '${widget.name}',
            widget.type.title,
          ]),
        ),
      ),
      body: refreshIndicator(
        onRefresh: _ctr.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(
                top: 7,
                left: Style.safeSpace + padding.left,
                right: Style.safeSpace + padding.right,
                bottom: padding.bottom + 100,
              ),
              sliver: SignalBuilder(
                builder: (_) => _buildBody(_ctr.loadingState.value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  late final gridDelegate = SliverGridDelegateWithExtentAndRatio(
    mainAxisSpacing: Style.cardSpace,
    crossAxisSpacing: Style.cardSpace,
    maxCrossAxisExtent: Grid.smallCardWidth,
    childAspectRatio: Style.aspectRatio,
    mainAxisExtent: MediaQuery.textScalerOf(context).scale(75),
  );

  Widget _buildBody(LoadingState<List<CoinLikeArcItem>?> loadingState) {
    return switch (loadingState) {
      Loading() => SliverGrid(
        gridDelegate: gridDelegate,
        delegate: const SliverSingleChildDelegate(
          count: 16,
          child: VideoCardVSkeleton(),
        ),
      ),
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemCount: response.length,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    _ctr.onLoadMore();
                  }
                  return MemberCoinLikeItem(item: response[index]);
                },
              )
            : HttpError(onReload: _ctr.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _ctr.onReload,
      ),
    };
  }
}
