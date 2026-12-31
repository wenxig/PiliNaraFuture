import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/style.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_floating_header.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_h.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/search/video_search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/pages/search_panel/video/controller.dart';
import 'package:pilinarafuture/pages/search_panel/view.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/app_scheme.dart';
import 'package:pilinarafuture/utils/grid.dart';

class SearchVideoPanel extends CommonSearchPanel {
  const SearchVideoPanel({
    super.key,
    required super.keyword,
    required super.tag,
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
          SearchVideoItemModel
        >
    with GridMixin, SearchVideoPanelMixin<SearchVideoPanel> {
  @override
  late final SearchVideoController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(
      SearchVideoController(
        keyword: widget.keyword,
        searchType: widget.searchType,
        tag: widget.tag,
      ),
      tag: widget.searchType.name + widget.tag,
    );
  }
}

mixin SearchVideoPanelMixin<S extends SearchVideoPanel>
    on
        CommonSearchPanelState<S, SearchVideoData, SearchVideoItemModel>,
        GridMixin {
  @override
  SearchVideoController get controller;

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
                            ..order = e == .totalrank ? '' : e.name
                            ..selectedType.value = e
                            ..onSortSearch(getBack: false),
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
                onPressed: () => controller.onShowFilterDialog(context),
                icon: SignalBuilder(
                  builder: (_) => Icon(
                    controller.includeKeywords.isNotEmpty ||
                            controller.excludeKeywords.isNotEmpty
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
        final columns = gridDelegate.getLayout(constraints).crossAxisCount;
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
                    PiliScheme.videoPush(aid, item.bvid, rootRpId: preview.id),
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
