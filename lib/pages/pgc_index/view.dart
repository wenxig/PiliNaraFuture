import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scroll_physics.dart'
    show tabBarView;
import 'package:pilinarafuture/common/widgets/self_sized_horizontal_list.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/motion/disclosure.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_index_result/list.dart';
import 'package:pilinarafuture/pages/pgc_index/controller.dart';
import 'package:pilinarafuture/pages/pgc_index/widgets/pgc_card_v_pgc_index.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/runtime/tab_children.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/grid.dart';

class CinemaIndexPage extends StatefulWidget {
  const CinemaIndexPage({super.key});
  @override
  State<CinemaIndexPage> createState() => _CinemaIndexPageState();
}

class _CinemaIndexPageState extends State<CinemaIndexPage> {
  final _children = TabChildren<int, PgcIndexController>();
  @override
  Widget build(BuildContext context) {
    final groups = [
      (type: 102, title: tr('routes.cinema.index.page.titles_5c55a679')),
      (type: 2, title: tr('routes.cinema.index.page.titles_03a3a327')),
      (type: 5, title: tr('routes.cinema.index.page.titles_e07efcdc')),
      (type: 3, title: tr('routes.cinema.index.page.titles_1688e428')),
      (type: 7, title: tr('routes.cinema.index.page.titles_6ad98bed')),
    ];
    return SimpleScaffold(
      appBar: AppBar(title: Text(tr('routes.cinema.index.page.text_9ac22d24'))),
      body: DefaultTabController(
        length: groups.length,
        child: Builder(
          builder: (context) {
            return Column(
              children: [
                ViewSafeArea(
                  child: TabBar(
                    tabs: [for (final group in groups) Tab(text: group.title)],
                    onTap: (index) {
                      if (!DefaultTabController.of(context).indexIsChanging) {
                        _children[groups[index].type]?.animateToTop();
                      }
                    },
                  ),
                ),
                Expanded(
                  child: tabBarView(
                    children: [
                      for (final group in groups)
                        PgcIndexPage(
                          indexType: group.type,
                          children: _children,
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
}

class PgcIndexPage extends StatefulWidget {
  const PgcIndexPage({super.key, this.indexType, this.children});
  final TabChildren<int, PgcIndexController>? children;

  final int? indexType;

  @override
  State<PgcIndexPage> createState() => _PgcIndexPageState();
}

class _PgcIndexPageState extends State<PgcIndexPage>
    with AutomaticKeepAliveClientMixin, ModelOwner {
  late final PgcIndexController _ctr;

  @override
  void initState() {
    super.initState();
    _ctr = own(PgcIndexController(widget.indexType));
    if ((widget.children, widget.indexType) case (
      final children?,
      final type?,
    )) {
      onDispose(children.attach(type, _ctr));
    }
  }

  @override
  bool get wantKeepAlive => widget.indexType != null;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    return widget.indexType == null
        ? SimpleScaffold(
            appBar: AppBar(
              title: Text(tr('pages.pgc_index.view.text_9ac22d24')),
            ),
            body: SignalBuilder(
              builder: (_) => _buildBody(theme, _ctr.conditionState.value),
            ),
          )
        : SignalBuilder(
            builder: (_) => _buildBody(theme, _ctr.conditionState.value),
          );
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<IndexFilter>> loadingState,
  ) {
    final padding = MediaQuery.viewPaddingOf(context);
    return switch (loadingState) {
      Loading() => m3eLoading,
      Success(:final response) => Builder(
        builder: (context) {
          final count = response.length;
          return Padding(
            padding: EdgeInsets.only(left: padding.left, right: padding.right),
            child: CustomScrollView(
              controller: _ctr.scrollController,
              slivers: [
                if (widget.indexType != null)
                  const SliverToBoxAdapter(child: SizedBox(height: 12)),
                if (count > 0)
                  SliverToBoxAdapter(
                    child: count > 5
                        ? SignalBuilder(
                            builder: (_) =>
                                _buildSortsWidget(theme, count, response),
                          )
                        : _buildSortsWidget(theme, count, response),
                  ),
                SliverPadding(
                  padding: EdgeInsets.only(
                    left: Style.safeSpace,
                    right: Style.safeSpace,
                    top: 12,
                    bottom: padding.bottom + 100,
                  ),
                  sliver: SignalBuilder(
                    builder: (_) => _buildList(_ctr.loadingState.value),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      Failure(:final errMsg) => scrollErrorWidget(
        errMsg: errMsg,
        onReload: () => _ctr
          ..conditionState.value = LoadingState.loading()
          ..getPgcIndexCondition(),
      ),
    };
  }

  Widget _buildSortsWidget(
    ThemeData theme,
    int count,
    List<IndexFilter> filters,
  ) {
    Widget row(int index) {
      final filter = filters[index];
      if (filter.choices.isEmpty) return const SizedBox.shrink();
      return SignalBuilder(
        builder: (_) {
          final selected = filter.selected.value;
          return SelfSizedHorizontalList(
            padding: index == 0
                ? const .symmetric(horizontal: 12)
                : const .fromLTRB(12, 10, 12, 0),
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemCount: filter.choices.length,
            itemBuilder: (_, i) {
              final choice = filter.choices[i];
              final active = selected == choice.value;
              return SearchText(
                bgColor: active
                    ? theme.colorScheme.secondaryContainer
                    : Colors.transparent,
                textColor: active
                    ? theme.colorScheme.onSecondaryContainer
                    : theme.colorScheme.onSurfaceVariant,
                text: choice.name,
                padding: const .symmetric(horizontal: 6, vertical: 3),
                onTap: (_) => _ctr.select(filter, choice),
              );
            },
          );
        },
      );
    }

    final visible = count > 5 ? count ~/ 2 : count;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var index = 0; index < visible; index++) row(index),
        if (count > 5) ...[
          ListMorph(
            open: _ctr.isExpand.value,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var index = visible; index < count; index++) row(index),
              ],
            ),
          ),
          const SizedBox(height: 8),
          PressTarget(
            behavior: .opaque,
            onTap: _ctr.isExpand.invert,
            child: Center(
              child: Row(
                mainAxisSize: .min,
                children: [
                  Text(
                    _ctr.isExpand.value
                        ? tr('pages.pgc_index.view.text_afd4b783')
                        : tr('pages.pgc_index.view.text_00bd3960'),
                    style: TextStyle(color: theme.colorScheme.outline),
                  ),
                  Icon(
                    _ctr.isExpand.value
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: theme.colorScheme.outline,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  SliverGridDelegateWithExtentAndRatio get gridDelegate =>
      SliverGridDelegateWithExtentAndRatio(
        mainAxisSpacing: Style.cardSpace,
        crossAxisSpacing: Style.cardSpace,
        maxCrossAxisExtent: Grid.smallCardWidth * 0.6,
        childAspectRatio: 0.75,
        mainAxisExtent: MediaQuery.textScalerOf(context).scale(50),
      );

  Widget _buildList(LoadingState<List<PgcIndexItem>?> loadingState) {
    return switch (loadingState) {
      Loading() => linearLoading,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    _ctr.onLoadMore();
                  }
                  return PgcCardVPgcIndex(item: response[index]);
                },
                itemCount: response.length,
              )
            : HttpError(onReload: _ctr.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _ctr.onReload,
      ),
    };
  }
}
