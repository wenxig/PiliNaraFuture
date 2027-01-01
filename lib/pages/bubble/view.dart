import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart'
    hide ListTile, SliverGridDelegateWithMaxCrossAxisExtent;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/keep_alive_wrapper.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/bubble/dyn_list.dart';
import 'package:pilinarafuture/pages/bubble/controller.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/tab_children.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';
import 'package:pilinarafuture/utils/grid.dart';

class BubblePage extends StatefulWidget {
  final TabChildren<String?, ScrollController>? links;
  final String input;

  const BubblePage({
    required this.input,
    super.key,
    this.links,
    this.categoryId,
  });

  final String? categoryId;

  @override
  State<BubblePage> createState() => _BubblePageState();
}

class _BubblePageState extends State<BubblePage>
    with
        AutomaticKeepAliveClientMixin,
        SingleTickerProviderStateMixin,
        ModelOwner {
  final _tabs = TabChildren<String?, ScrollController>();
  late final BubbleController _controller;

  @override
  void initState() {
    super.initState();
    _controller = own(BubbleController(widget.input, widget.categoryId, this));
    if (widget.links case final links?) {
      onDispose(links.attach(widget.categoryId, _controller.scrollController));
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final padding = MediaQuery.viewPaddingOf(context);
    Widget child = refreshIndicator(
      onRefresh: _controller.onRefresh,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        controller: _controller.scrollController,
        slivers: [
          SliverPadding(
            padding: EdgeInsets.only(bottom: padding.bottom + 100),
            sliver: LoadView.sliver(
              source: _controller.loadingState,
              builder: (_, state) => _buildBody(state),
            ),
          ),
        ],
      ),
    );
    if (widget.categoryId != null) {
      return child;
    } else {
      child = ScaffoldLayout(
        body: child,
        fab: Padding(
          padding: .only(
            right: kFloatingActionButtonMargin,
            bottom: kFloatingActionButtonMargin + padding.bottom,
          ),
          child: SignalBuilder(
            builder: (_) {
              final sortInfo = _controller.sortInfo.value;
              if (sortInfo == null || sortInfo.showSort != true) {
                return const SizedBox.shrink();
              }
              final item = sortInfo.sortItems?.firstWhereOrNull(
                (e) => e.sortType == sortInfo.curSortType,
              );
              if (item != null) {
                return FloatingActionButton.extended(
                  tooltip: tr('pages.bubble.view.tooltip_a96c9a85'),
                  onPressed: () => showAppDialog(
                    context: context,
                    builder: (context) => SimpleDialog(
                      clipBehavior: .hardEdge,
                      contentPadding: const .symmetric(vertical: 12),
                      children: sortInfo.sortItems!.map((e) {
                        final isSelected = item.sortType == e.sortType;
                        return ListTile(
                          dense: true,
                          enabled: !isSelected,
                          onTap: () {
                            if (!finishRoute(context)) return;
                            if (!isSelected) {
                              _controller.onSort(e.sortType);
                            }
                          },
                          title: Text(
                            e.text!,
                            style: const TextStyle(fontSize: 14),
                          ),
                          trailing: isSelected
                              ? const Icon(size: 22, Icons.check)
                              : null,
                        );
                      }).toList(),
                    ),
                  ),
                  icon: const Icon(Icons.sort, size: 20),
                  label: Text(item.text!),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    }
    return SimpleScaffold(
      appBar: AppBar(
        title: SignalBuilder(
          builder: (_) {
            final tribeName = _controller.tribeName.value;
            if (tribeName == null) {
              return const SizedBox.shrink();
            }
            return Text(tr('pages.bubble.view.text_759e4fc7', [tribeName]));
          },
        ),
      ),
      body: Padding(
        padding: EdgeInsets.only(left: padding.left, right: padding.right),
        child: SignalBuilder(
          builder: (_) {
            final tabs = _controller.tabs.value;
            if (tabs == null || tabs.isEmpty) {
              return child;
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TabBar(
                  isScrollable: true,
                  tabAlignment: .start,
                  controller: _controller.tabController,
                  onTap: (index) {
                    if (!_controller.tabController!.indexIsChanging) {
                      (index == 0
                              ? _controller.scrollController
                              : _tabs[tabs[index].id])
                          ?.animToTop();
                    }
                  },
                  tabs: tabs.map((item) => Tab(text: item.name!)).toList(),
                ),
                Expanded(
                  child: tabBarView(
                    controller: _controller.tabController,
                    children: [
                      KeepAliveWrapper(child: child),
                      ...tabs
                          .skip(1)
                          .map(
                            (item) => BubblePage(
                              input: widget.input,
                              categoryId: item.id,
                              links: _tabs,
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  late final gridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
    mainAxisExtent: 56,
    maxCrossAxisExtent: 2 * Grid.smallCardWidth,
  );

  Widget _buildBody(LoadingState<List<DynList>?> loadingState) {
    switch (loadingState) {
      case Loading():
        return const SliverFillRemaining(child: m3eLoading);
      case Success(:final response):
        if (response != null && response.isNotEmpty) {
          return SliverGrid.builder(
            gridDelegate: gridDelegate,
            itemBuilder: (context, index) {
              if (index == response.length - 1) {
                _controller.onLoadMore();
              }
              final item = response[index];
              return Material(
                type: .transparency,
                child: ListTile(
                  safeArea: false,
                  visualDensity: .standard,
                  onTap: () => nav.open(
                    RouteId.articlePage,
                    parameters: {'id': item.dynId!, 'type': 'opus'},
                  ),
                  title: Text(item.title!, maxLines: 1, overflow: .ellipsis),
                  trailing: item.meta?.timeText == null
                      ? null
                      : Text(
                          item.meta!.timeText!,
                          style: const TextStyle(fontSize: 13),
                        ),
                ),
              );
            },
            itemCount: response.length,
          );
        }
        return HttpError(onReload: _controller.onReload);
      case Failure(:final errMsg):
        return HttpError(errMsg: errMsg, onReload: _controller.onReload);
    }
  }

  @override
  bool get wantKeepAlive => widget.categoryId != null;
}
