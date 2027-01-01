import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/fav/fav_note/list.dart';
import 'package:pilinarafuture/pages/fav/note/controller.dart';
import 'package:pilinarafuture/pages/fav/note/widget/item.dart';
import 'package:pilinarafuture/pages/fav/pgc/pgc_layout.dart';
import 'package:pilinarafuture/runtime/tab_children.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/grid.dart';

class FavNoteChildPage extends StatefulWidget {
  final TabChildren<bool, ScrollController> links;
  const FavNoteChildPage({
    super.key,
    required this.links,
    required this.isPublish,
  });

  final bool isPublish;

  @override
  State<FavNoteChildPage> createState() => _FavNoteChildPageState();
}

class _FavNoteChildPageState extends State<FavNoteChildPage>
    with AutomaticKeepAliveClientMixin, GridMixin, ModelOwner {
  late final FavNoteController _favNoteController;

  @override
  void initState() {
    super.initState();
    _favNoteController = own(FavNoteController(widget.isPublish));
    onDispose(
      widget.links.attach(
        widget.isPublish,
        _favNoteController.scrollController,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final padding = MediaQuery.viewPaddingOf(context);
    return PgcLayout(
      body: refreshIndicator(
        onRefresh: _favNoteController.onRefresh,
        child: CustomScrollView(
          controller: _favNoteController.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(bottom: padding.bottom + 100),
              sliver: SignalBuilder(
                builder: (_) =>
                    _buildBody(_favNoteController.loadingState.value),
              ),
            ),
          ],
        ),
      ),
      toolbar: SignalBuilder(
        builder: (_) => AnimatedSlide(
          curve: AppMotion.out,
          offset: _favNoteController.enableMultiSelect.value
              ? const Offset(0, -1)
              : Offset.zero,
          duration: const Duration(milliseconds: 150),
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
                  tooltip: tr('pages.fav.note.child_view.tooltip_2cd0f3be'),
                  context: context,
                  icon: const Icon(Icons.clear),
                  onPressed: _favNoteController.onDisable,
                ),
                const SizedBox(width: 12),
                SignalBuilder(
                  builder: (_) => Checkbox(
                    value: _favNoteController.allSelected,
                    onChanged: (value) {
                      _favNoteController.handleSelect(
                        checked: !_favNoteController.allSelected,
                        disableSelect: false,
                      );
                    },
                  ),
                ),
                PressTarget(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => _favNoteController.handleSelect(
                    checked: !_favNoteController.allSelected,
                    disableSelect: false,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.only(
                      top: 14,
                      bottom: 14,
                      right: 12,
                    ),
                    child: Text(tr('pages.fav.note.child_view.text_3a5040b6')),
                  ),
                ),
                const Spacer(),
                FilledButton.tonal(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () {
                    if (_favNoteController.checkedCount != 0) {
                      showConfirmDialog(
                        context: context,
                        title: Text(
                          tr('pages.fav.note.child_view.text_5c5a1bfb'),
                        ),
                        onConfirm: _favNoteController.onRemove,
                      );
                    }
                  },
                  child: Text(tr('pages.fav.note.child_view.text_2f9daa82')),
                ),
                const SizedBox(width: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(LoadingState<List<FavNoteItemModel>?> loadingState) {
    return switch (loadingState) {
      Loading() => gridSkeleton,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    _favNoteController.onLoadMore();
                  }
                  final item = response[index];
                  return FavNoteItem(
                    item: item,
                    ctr: _favNoteController,
                    onSelect: () => _favNoteController.onSelect(item),
                  );
                },
                itemCount: response.length,
              )
            : HttpError(onReload: _favNoteController.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _favNoteController.onReload,
      ),
    };
  }

  @override
  bool get wantKeepAlive => true;
}
