import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/fav_pgc_item.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/watch_status.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/fav/fav_pgc/list.dart';
import 'package:pilinarafuture/pages/fav/pgc/controller.dart';
import 'package:pilinarafuture/pages/fav/pgc/pgc_layout.dart';
import 'package:pilinarafuture/pages/fav/pgc/widget/item.dart';
import 'package:pilinarafuture/utils/grid.dart';

class FavPgcChildPage extends StatefulWidget {
  const FavPgcChildPage({super.key, required this.controller});
  final FavPgcController controller;

  @override
  State<FavPgcChildPage> createState() => _FavPgcChildPageState();
}

class _FavPgcChildPageState extends State<FavPgcChildPage>
    with AutomaticKeepAliveClientMixin, GridMixin {
  FavPgcController get _favPgcController => widget.controller;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    return PgcLayout(
      body: refreshIndicator(
        onRefresh: _favPgcController.onRefresh,
        child: CustomScrollView(
          controller: _favPgcController.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(bottom: padding.bottom + 100),
              sliver: SignalBuilder(
                builder: (_) =>
                    _buildBody(_favPgcController.loadingState.value),
              ),
            ),
          ],
        ),
      ),
      toolbar: SignalBuilder(
        builder: (_) => AnimatedSlide(
          curve: AppMotion.out,
          offset: _favPgcController.enableMultiSelect.value
              ? const Offset(0, -1)
              : Offset.zero,
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : AppMotion.title,
          child: Container(
            padding: .only(bottom: padding.bottom),
            decoration: BoxDecoration(
              color: theme.colorScheme.onInverseSurface,
              border: Border(
                top: BorderSide(
                  width: 0.5,
                  color: theme.colorScheme.outline.withValues(alpha: 0.5),
                ),
              ),
            ),
            child: Row(
              children: [
                const SizedBox(width: 16),
                iconButton(
                  size: 32,
                  tooltip: tr('pages.fav.pgc.child_view.tooltip_2cd0f3be'),
                  context: context,
                  icon: const Icon(Icons.clear),
                  onPressed: _favPgcController.handleSelect,
                ),
                const SizedBox(width: 12),
                SignalBuilder(
                  builder: (_) => Checkbox(
                    value: _favPgcController.allSelected,
                    onChanged: (value) {
                      _favPgcController.handleSelect(
                        checked: !_favPgcController.allSelected,
                        disableSelect: false,
                      );
                    },
                  ),
                ),
                PressTarget(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _favPgcController.handleSelect(
                    checked: !_favPgcController.allSelected,
                    disableSelect: false,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: 14,
                      bottom: 14,
                      right: 12,
                    ),
                    child: Text(tr('pages.fav.pgc.child_view.text_3a5040b6')),
                  ),
                ),
                const Spacer(),
                ...WatchStatus.values
                    .where((item) => item != _favPgcController.status)
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(left: 25),
                        child: PressTarget(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (_favPgcController.checkedCount != 0) {
                              _favPgcController.change(
                                _favPgcController.allChecked,
                                item,
                              );
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: 14,
                              horizontal: 5,
                            ),
                            child: Text(
                              tr('pages.fav.pgc.child_view.text_6250b51d', [
                                item.title,
                              ]),
                              style: TextStyle(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                const SizedBox(width: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(LoadingState<List<FavPgcItemModel>?> loadingState) {
    return switch (loadingState) {
      Loading() => SliverGrid(
        gridDelegate: gridDelegate,
        delegate: const SliverSingleChildDelegate(
          count: 10,
          child: FavPgcItemSkeleton(),
        ),
      ),
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    _favPgcController.onLoadMore();
                  }
                  final item = response[index];
                  return FavPgcItem(
                    item: item,
                    ctr: _favPgcController,
                    onSelect: () => _favPgcController.onSelect(item),
                    onUpdateStatus: () => showPgcFollowDialog(
                      context: context,
                      target: _favPgcController.shelf.target,
                      followStatus: _favPgcController.status.code,
                      onUpdateStatus: (code) => _favPgcController.change(
                        [item],
                        code == -1
                            ? null
                            : WatchStatus.values.firstWhere(
                                (e) => e.code == code,
                              ),
                      ),
                    ),
                  );
                },
                itemCount: response.length,
              )
            : HttpError(onReload: _favPgcController.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _favPgcController.onReload,
      ),
    };
  }

  @override
  bool get wantKeepAlive => true;
}
