import 'package:material_ui/material_ui.dart'
    hide SliverGridDelegateWithMaxCrossAxisExtent;
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/loading_widget.dart'
    show m3eLoading;
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/collection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/fav/fav_topic/topic_item.dart';
import 'package:pilinarafuture/pages/fav/topic/controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/grid.dart';

class FavTopicPage extends StatefulWidget {
  const FavTopicPage({super.key, required this.onAttach});
  final VoidCallback Function(ScrollController) onAttach;

  @override
  State<FavTopicPage> createState() => _FavTopicPageState();
}

class _FavTopicPageState extends State<FavTopicPage>
    with AutomaticKeepAliveClientMixin, ModelOwner {
  late final FavTopicController _controller = own(FavTopicController());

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
              left: Style.safeSpace,
              right: Style.safeSpace,
              top: Style.safeSpace,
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

  late final gridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    maxCrossAxisExtent: Grid.smallCardWidth,
    mainAxisExtent: MediaQuery.textScalerOf(context).scale(30),
  );

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<FavTopicItem>?> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => const SliverToBoxAdapter(
        child: SizedBox(height: 125, child: m3eLoading),
      ),
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) {
                  if (index == response.length - 1) {
                    _controller.onLoadMore();
                  }
                  final item = response[index];

                  void onLongPress() => showConfirmDialog(
                    context: context,
                    title: Text(tr('pages.fav.topic.view.text_787ea71e')),
                    onConfirm: () => removeFavorite(_controller, item),
                  );

                  return Material(
                    color: theme.colorScheme.onInverseSurface,
                    borderRadius: const BorderRadius.all(Radius.circular(6)),
                    child: InkWell(
                      onTap: () => nav.open(
                        RouteId.dynTopic,
                        parameters: {
                          'id': item.id!.toString(),
                          'name': item.name!,
                        },
                      ),
                      onLongPress: onLongPress,
                      onSecondaryTap: PlatformUtils.isMobile
                          ? null
                          : onLongPress,
                      borderRadius: const BorderRadius.all(Radius.circular(6)),
                      child: Container(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        child: Text(
                          '# ${item.name}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                  );
                },
                itemCount: response.length,
              )
            : HttpError(onReload: _controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }
}
