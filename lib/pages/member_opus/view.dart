import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/space_opus.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/dynamic/v2.pb.dart'
    show OpusFlowItem;
import 'package:pilinarafuture/models_new/space/space/tab2.dart';
import 'package:pilinarafuture/pages/common/fab_mixin.dart';
import 'package:pilinarafuture/pages/member_opus/controller.dart';
import 'package:pilinarafuture/pages/member_opus/widgets/collection_item.dart';
import 'package:pilinarafuture/pages/member_opus/widgets/space_opus_item_grpc.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/waterfall.dart';

class MemberOpus extends StatefulWidget {
  const MemberOpus({
    super.key,
    this.isSingle = false,
    required this.filter,
    required this.onCollapse,
    required this.mid,
  });

  final bool isSingle;
  final List<SpaceTabFilter>? filter;
  final VoidCallback onCollapse;
  final int mid;

  @override
  State<MemberOpus> createState() => _MemberOpusState();
}

class _MemberOpusState extends State<MemberOpus>
    with
        AutomaticKeepAliveClientMixin,
        SingleTickerProviderStateMixin,
        BaseFabMixin,
        LazyFabMixin,
        ModelOwner {
  late final MemberOpusController _controller;
  late ColorScheme colorScheme;

  @override
  void initState() {
    super.initState();
    _controller = own(
      MemberOpusController(
        mid: widget.mid,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = .of(context);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    return ScaffoldLayout(
      body: refreshIndicator(
        isClampingScrollPhysics: true,
        onRefresh: _controller.onRefresh,
        child: fabAnimWrapper(
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: EdgeInsets.only(
                  top: widget.isSingle ? 12 : 0,
                  left: Style.safeSpace,
                  right: Style.safeSpace,
                  bottom: bottom + 100,
                ),
                sliver: LoadView.sliver(
                  source: _controller.loadingState,
                  builder: (_, state) => _buildBody(state),
                ),
              ),
            ],
          ),
        ),
      ),
      fab: widget.filter?.isNotEmpty == true
          ? SlideTransition(
              position: fabAnimation,
              child: Padding(
                padding: .only(
                  right: kFloatingActionButtonMargin,
                  bottom: kFloatingActionButtonMargin + bottom,
                ),
                child: FloatingActionButton.extended(
                  onPressed: () => showAppDialog(
                    context: context,
                    builder: (context) => SimpleDialog(
                      clipBehavior: Clip.hardEdge,
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 12,
                      ),
                      children: widget.filter!
                          .map(
                            (e) => ListTile(
                              dense: true,
                              onTap: () {
                                if (e == _controller.type.value) {
                                  return;
                                }
                                finishRoute(context);
                                _controller
                                  ..type.value = e
                                  ..onReload();
                              },
                              tileColor: e == _controller.type.value
                                  ? ColorScheme.of(context).onInverseSurface
                                  : null,
                              title: Text(
                                e.text ?? e.tabName!,
                                style: const TextStyle(fontSize: 14),
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                  icon: const Icon(size: 20, Icons.sort),
                  label: SignalBuilder(
                    builder: (_) {
                      final type = _controller.type.value;
                      return Text(type.text ?? type.tabName!);
                    },
                  ),
                ),
              ),
            )
          : null,
    );
  }

  late final gridDelegate = SliverSimpleGridDelegateWithMaxCrossAxisExtent_(
    maxCrossAxisExtent: Grid.smallCardWidth,
  );

  Widget _buildBody(LoadingState<List<OpusFlowItem>?> loadingState) {
    switch (loadingState) {
      case Loading():
        return SliverMasonryGrid(
          mainAxisSpacing: Style.safeSpace,
          crossAxisSpacing: Style.safeSpace,
          gridDelegate: gridDelegate,
          delegate: const SliverSingleChildDelegate(
            count: 10,
            child: SpaceOpusSkeleton(),
          ),
        );
      case Success(:final response):
        if (response != null && response.isNotEmpty) {
          final child = SliverMasonryGrid(
            mainAxisSpacing: Style.safeSpace,
            crossAxisSpacing: Style.safeSpace,
            gridDelegate: gridDelegate,
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                if (index == response.length - 1) {
                  _controller.onLoadMore();
                }
                return SpaceOpusItemGrpc(item: response[index]);
              },
              childCount: response.length,
            ),
          );
          if (_controller.collection case final collection?
              when collection.allCollections.isNotEmpty) {
            return SliverMainAxisGroup(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const .only(bottom: 10),
                    child: Text(
                      collection.title,
                      style: TextStyle(color: colorScheme.outline),
                    ),
                  ),
                ),
                SliverToBoxAdapter(
                  child: CollectionSection(
                    collection: collection,
                    onCollapse: widget.onCollapse,
                  ),
                ),
                child,
              ],
            );
          }
          return child;
        }
        return HttpError(onReload: _controller.onReload);
      case Failure(:final errMsg):
        return HttpError(
          errMsg: errMsg,
          onReload: _controller.onReload,
        );
    }
  }

  @override
  bool get wantKeepAlive => true;
}
