import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/video_card_v.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/button/more_btn.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_pinned_header.dart';
import 'package:pilinarafuture/design/caption_grid.dart';
import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/tuples.dart';
import 'package:pilinarafuture/http/web_theme.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_data_list_item.dart';
import 'package:pilinarafuture/models_new/live/live_feed_index/card_list.dart';
import 'package:pilinarafuture/pages/home/controller.dart';
import 'package:pilinarafuture/pages/home/home_preview_scope.dart';
import 'package:pilinarafuture/pages/live/controller.dart';
import 'package:pilinarafuture/pages/live/widgets/live_item_app.dart';
import 'package:pilinarafuture/pages/live/widgets/sliver_pinned_header.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/card_grid.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/runtime/view_model.dart';

class LivePage extends StatefulWidget {
  const LivePage({super.key});

  @override
  State<LivePage> createState() => _LivePageState();
}

class _LivePageState extends State<LivePage>
    with AutomaticKeepAliveClientMixin, ModelOwner {
  late final LiveController controller = own(LiveController());
  late TextScaler textScaler;
  late ColorScheme colorScheme;

  @override
  void initState() {
    super.initState();
    final home = context.maybeReadFeature<HomeController>();
    if (home != null) {
      onDispose(home.panes.attach(.live, controller));
    }
  }

  @override
  bool get wantKeepAlive => true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    textScaler = MediaQuery.textScalerOf(context);
    colorScheme = ColorScheme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Container(
      clipBehavior: Clip.hardEdge,
      margin: const EdgeInsets.symmetric(horizontal: Style.safeSpace),
      decoration: const BoxDecoration(borderRadius: Style.mdRadius),
      child: refreshIndicator(
        key: HomePreviewScope.of(context) ? null : controller.refreshKey,
        onRefresh: controller.onRefresh,
        child: CustomScrollView(
          controller: controller.scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SignalBuilder(builder: (_) => _buildTop(controller.topState.value)),
            LoadView.sliver(
              source: controller.loadingState,
              builder: (_, state) => _buildBody(state),
            ),
            const SliverPadding(padding: .only(bottom: 100)),
          ],
        ),
      ),
    );
  }

  Widget _buildTop(Pair<LiveCardList?, LiveCardList?> data) {
    final list = data.second?.cardData?.areaEntranceV3?.list;
    if (list == null) return const SliverToBoxAdapter();

    final areaHeight = 10.0 + textScaler.scale(14);
    final area = _buildLiveArea(list, areaHeight);

    final follow = data.first;
    if (follow != null) {
      return LiveSliverPinnedHeader(
        areaHeight: areaHeight + 16 /* padding */,
        backgroundColor: colorScheme.surface,
        callback: controller.onTopHeightChanged,
        child: Column(children: [..._buildFollowList(follow), area]),
      );
    }

    controller.onTopHeightChanged(0.0);
    return SliverPinnedHeader(
      backgroundColor: colorScheme.surface,
      child: area,
    );
  }

  Widget _buildLiveArea(List<CardLiveItem> list, double areaHeight) {
    return Padding(
      padding: const .symmetric(vertical: 8.0),
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              // 10+14*textScaler
              height: areaHeight,
              child: SignalBuilder(
                builder: (_) {
                  final areaIndex = controller.areaIndex.value;
                  return ListView.separated(
                    scrollDirection: .horizontal,
                    padding: const .only(right: 8),
                    physics: const AlwaysScrollableScrollPhysics(),
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final isFirst = index == 0;
                      late final item = list[index - 1];
                      final isCurr = index == areaIndex;
                      return SearchText(
                        height: 1,
                        fontSize: 14,
                        padding: const .symmetric(horizontal: 8, vertical: 5),
                        text: isFirst
                            ? tr('pages.live.view.text_1452deaf')
                            : item.title!,
                        bgColor: isCurr
                            ? colorScheme.secondaryContainer
                            : Colors.transparent,
                        textColor: isCurr
                            ? colorScheme.onSecondaryContainer
                            : null,
                        onTap: (_) => controller.onSelectArea(
                          index,
                          isFirst ? null : item,
                        ),
                      );
                    },
                    itemCount: list.length + 1,
                  );
                },
              ),
            ),
          ),
          iconButton(
            size: 26,
            iconSize: 18,
            context: context,
            tooltip: tr('pages.live.view.tooltip_2ffa361b', [
              controller.showFirstFrame
                  ? tr('pages.live.view.argument_ccbb5ee6')
                  : tr('pages.live.view.argument_0eee5141'),
            ]),
            icon: controller.showFirstFrame
                ? const Icon(MdiIcons.alphaFBox)
                : const Icon(MdiIcons.image),
            onPressed: () {
              controller.showFirstFrame = !controller.showFirstFrame;
              setState(() {});
            },
          ),
          const SizedBox(width: 8),
          iconButton(
            size: 26,
            iconSize: 16,
            context: context,
            tooltip: tr('pages.live.view.tooltip_0f05a7a1'),
            icon: const Icon(Icons.gamepad),
            onPressed: () => nav.open(
              RouteId.webview,
              parameters: {
                'uaType': 'mob',
                'url':
                    'https://www.bilibili.com/h5/match/data/home?navhide=1&${webThemeQuery(colorScheme.isDark)}',
              },
            ),
          ),
          const SizedBox(width: 8),
          iconButton(
            size: 26,
            iconSize: 16,
            context: context,
            tooltip: tr('pages.live.view.tooltip_b709cb12'),
            icon: const Icon(Icons.widgets),
            onPressed: () => nav.open(RouteId.liveArea),
          ),
        ],
      ),
    );
  }

  CaptionGridDelegate get gridDelegate => CaptionGridDelegate(
    mainAxisSpacing: Style.cardSpace,
    crossAxisSpacing: Style.cardSpace,
    maxCrossAxisExtent: Grid.smallCardWidth,
    childAspectRatio: Style.aspectRatio,
    captionExtent: textScaler.scale(90),
  );

  Widget _buildBody(LoadingState<List?> loadingState) {
    return switch (loadingState) {
      Loading() => SliverPadding(
        padding: const .only(top: Style.cardSpace),
        sliver: SliverGrid(
          gridDelegate: gridDelegate,
          delegate: const SliverSingleChildDelegate(
            child: VideoCardVSkeleton(),
            count: 10,
          ),
        ),
      ),
      Success(:final response) => SliverMainAxisGroup(
        slivers: [
          if (controller.newTags case final newTags? when newTags.isNotEmpty)
            SliverPinnedHeader(
              backgroundColor: colorScheme.surface,
              child: SizedBox(
                // 8+10+13*textScaler
                height: 18.0 + textScaler.scale(13),
                child: SignalBuilder(
                  builder: (_) {
                    final tagIndex = controller.tagIndex.value;
                    return ListView.separated(
                      scrollDirection: .horizontal,
                      padding: const .only(bottom: 8),
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemBuilder: (context, index) {
                        final item = newTags[index];
                        final isCurr = index == tagIndex;
                        return SearchText(
                          height: 1,
                          fontSize: 13,
                          padding: const .symmetric(horizontal: 8, vertical: 5),
                          text: item.name!,
                          bgColor: isCurr
                              ? colorScheme.secondaryContainer
                              : Colors.transparent,
                          textColor: isCurr
                              ? colorScheme.onSecondaryContainer
                              : null,
                          onTap: (value) =>
                              controller.onSelectTag(index, item.sortType),
                        );
                      },
                      itemCount: newTags.length,
                    );
                  },
                ),
              ),
            ),
          response != null && response.isNotEmpty
              ? SliverGrid.builder(
                  gridDelegate: gridDelegate,
                  itemBuilder: (context, index) {
                    if (index == response.length - 1) {
                      controller.onLoadMore();
                    }
                    final item = response[index];
                    if (item is LiveCardList) {
                      return LiveCardVApp(
                        item: item.cardData!.smallCardV1!,
                        showFirstFrame: controller.showFirstFrame,
                      );
                    }
                    return LiveCardVApp(
                      item: item,
                      showFirstFrame: controller.showFirstFrame,
                    );
                  },
                  itemCount: response.length,
                )
              : HttpError(onReload: controller.onReload),
        ],
      ),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: controller.onReload,
      ),
    };
  }

  Iterable<Widget> _buildFollowList(LiveCardList item) sync* {
    final totalCount = item.cardData?.myIdolV1?.extraInfo?.totalCount ?? 0;
    final list = item.cardData?.myIdolV1?.list;
    final hasFollow = list != null && list.isNotEmpty;
    yield Padding(
      padding: hasFollow
          ? const .symmetric(vertical: 8.0)
          : const .only(top: 8),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          Text.rich(
            TextSpan(
              children: [
                TextSpan(text: tr('pages.live.view.text_f5e4c207')),
                TextSpan(
                  text: totalCount.toString(),
                  style: TextStyle(fontSize: 13, color: colorScheme.primary),
                ),
                TextSpan(
                  text: tr('pages.live.view.text_26e3f5e7'),
                  style: TextStyle(fontSize: 13, color: colorScheme.outline),
                ),
              ],
            ),
          ),
          moreTextButton(
            onTap: () => nav.open(RouteId.liveFollow),
            color: colorScheme.outline,
          ),
        ],
      ),
    );
    if (hasFollow) {
      yield _buildFollowBody(list, totalCount);
    }
  }

  Widget _buildFollowBody(List<CardLiveItem> followList, int totalCount) {
    final listLength = followList.length;
    return SizedBox(
      // 3+4+45+6+2+12*textScaler
      height: 60.0 + textScaler.scale(12),
      child: CustomScrollView(
        scrollDirection: Axis.horizontal,
        controller: controller.followController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverFixedExtentList.builder(
            itemExtent: 70,
            itemCount: totalCount > listLength ? listLength + 1 : listLength,
            itemBuilder: (context, index) {
              if (index == listLength) {
                return Align(
                  alignment: const Alignment(0, -0.3),
                  child: PressTarget(
                    onTap: () => nav.open(RouteId.liveFollow),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        shape: .circle,
                        color: colorScheme.onInverseSurface,
                      ),
                      child: Icon(
                        Icons.keyboard_arrow_right,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }
              final item = followList[index];
              return Padding(
                padding: const .only(right: 5),
                child: SizedBox(
                  width: 65,
                  child: PressTarget(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => nav.live(item.roomid),
                    onLongPress: () {
                      Feedback.forLongPress(context);
                      nav.space(item.uid);
                    },
                    onSecondaryTap: PlatformUtils.isMobile
                        ? null
                        : () => nav.space(item.uid),
                    child: Column(
                      spacing: 6,
                      mainAxisSize: .min,
                      children: [
                        Container(
                          padding: const .all(2),
                          decoration: BoxDecoration(
                            border: Border.all(
                              width: 1.5,
                              color: colorScheme.primary,
                              strokeAlign: BorderSide.strokeAlignInside,
                            ),
                            shape: .circle,
                          ),
                          child: PendantAvatar(
                            item.face,
                            size: 45,
                            mid: item.uid,
                          ),
                        ),
                        Text(
                          item.uname!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, height: 1),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
