import 'package:flutter/rendering.dart' show SliverGridRegularTileLayout;
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/widgets/sliver/sliver_floating_header.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_h.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/search/video_search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/pages/search_panel/filters.dart';
import 'package:pilinarafuture/pages/search_panel/video/controller.dart';
import 'package:pilinarafuture/pages/search_panel/view.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';

class SearchVideoPanel extends CommonSearchPanel<SearchVideoController> {
  const SearchVideoPanel({
    super.key,
    required super.session,
    super.create = SearchVideoController.new,
    required super.searchType,
  });

  @override
  State<SearchVideoPanel> createState() => _SearchVideoPanelState();
}

class _SearchVideoPanelState
    extends
        CommonSearchPanelState<
          SearchVideoPanel,
          SearchVideoData,
          SearchVideoItemModel,
          SearchVideoController
        >
    with
        GridMixin,
        SearchVideoPanelMixin<SearchVideoPanel, SearchVideoController> {}

mixin SearchVideoPanelMixin<
  S extends CommonSearchPanel<M>,
  M extends SearchVideoController
>
    on
        CommonSearchPanelState<S, SearchVideoData, SearchVideoItemModel, M>,
        GridMixin {
  @override
  String? getTitle(SearchVideoItemModel item) => item.title;

  @override
  Iterable<String>? getTags(SearchVideoItemModel item) {
    if (item.isLive == true || item.isPugv == true) return null;
    return item.tag
            ?.split(',')
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty) ??
        const <String>[];
  }

  @override
  Widget buildHeader() {
    return SliverFloatingHeaderWidget(
      backgroundColor: colorScheme.surface,
      child: Padding(
        padding: const .fromLTRB(12, 0, 12, 4),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Wrap(
                  children: [
                    for (final e in ArchiveFilterType.values)
                      SignalBuilder(
                        builder: (_) => SearchText(
                          fontSize: 13,
                          text: e.desc,
                          bgColor: Colors.transparent,
                          textColor: controller.selectedType.value == e
                              ? colorScheme.primary
                              : colorScheme.outline,
                          onTap: (_) => controller
                            ..selectedType.value = e
                            ..onReload(),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const VerticalDivider(indent: 7, endIndent: 8),
            const SizedBox(width: 3),
            SizedBox(
              width: 32,
              height: 32,
              child: IconButton(
                tooltip: tr('pages.search_panel.video.view.tooltip_b5f15473'),
                style: const ButtonStyle(
                  padding: WidgetStatePropertyAll(EdgeInsets.zero),
                ),
                onPressed: () => showSearchFilters(context, controller),
                icon: SignalBuilder(
                  builder: (_) => Icon(
                    controller.hasKeywordFilter
                        ? Icons.filter_list
                        : Icons.filter_list_off,
                    size: 18,
                    color: colorScheme.primary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget buildList(List<SearchVideoItemModel> list) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final layout = gridDelegate.getLayout(constraints);
        final columns = layout is SliverGridRegularTileLayout
            ? layout.crossAxisCount
            : 1;
        return SliverList.builder(
          itemCount: (list.length / columns).ceil(),
          itemBuilder: (context, row) {
            final start = row * columns;
            if (start + columns >= list.length) controller.onLoadMore();
            return Row(
              crossAxisAlignment: .start,
              children: [
                for (var i = start; i < start + columns; i++)
                  Expanded(
                    child: i < list.length
                        ? _card(list[i], i)
                        : const SizedBox.shrink(),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _card(SearchVideoItemModel item, int index) {
    final aid = item.aid;
    return Column(
      mainAxisSize: .min,
      children: [
        SizedBox(
          height: gridDelegate.mainAxisExtent,
          child: VideoCardH(
            videoItem: item,
            onRemove: () => controller.loadingState
              ..value.dataOrNull?.remove(item)
              ..notifyMutation(),
          ),
        ),
        // 搜索接口只提供评论数，限制额外请求，避免滚动时逐条拉取评论。
        if (index < 3 &&
            aid != null &&
            aid > 0 &&
            item.isLive != true &&
            item.isPugv != true &&
            (item.stat as SearchStat).reply != 0)
          FutureBuilder<VideoReplyPreview?>(
            key: ValueKey(aid),
            future: controller.previewFor(aid),
            builder: (context, snapshot) {
              final preview = snapshot.data;
              if (preview == null) return const SizedBox.shrink();
              return InkWell(
                onTap: () =>
                    nav.links.video(aid, item.bvid, rootRpId: preview.id),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: Style.safeSpace,
                    vertical: 6,
                  ),
                  child: Row(
                    spacing: 6,
                    children: [
                      Icon(
                        Icons.chat_bubble_outline,
                        size: 14,
                        color: colorScheme.outline,
                      ),
                      Expanded(
                        child: Text(
                          '${preview.author}：${preview.text}',
                          maxLines: 1,
                          overflow: .ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        const SizedBox(height: 2),
      ],
    );
  }

  @override
  Widget get buildLoading => gridSkeleton;
}
