import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_pinned_header.dart';
import 'package:pilinarafuture/design/collapsing_app_bar.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/design/motion/count.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/tuples.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/web_theme.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/fold_card_item.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/item.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_top/top_details.dart';
import 'package:pilinarafuture/pages/common/fab_mixin.dart';
import 'package:pilinarafuture/pages/dynamics/widgets/dynamic_panel.dart';
import 'package:pilinarafuture/pages/dynamics_create/view.dart';
import 'package:pilinarafuture/pages/dynamics_topic/controller.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/presentation/refresh.dart';
import 'package:pilinarafuture/presentation/results.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/waterfall.dart';

class DynTopicPage extends StatefulWidget {
  const DynTopicPage({super.key, required this.id, this.name});
  final String id;
  final String? name;

  @override
  State<DynTopicPage> createState() => _DynTopicPageState();
}

class _DynTopicPageState extends State<DynTopicPage>
    with
        DynMixin,
        SingleTickerProviderStateMixin,
        BaseFabMixin,
        FabMixin,
        ModelOwner {
  late EdgeInsets padding;
  late ColorScheme colorScheme;
  late final DynTopicController _controller = own(
    DynTopicController(widget.id, widget.name),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
    padding = MediaQuery.viewPaddingOf(context);
  }

  @override
  Widget build(BuildContext context) {
    return SimpleScaffold(
      body: AppRefresh(
        onRefresh: _controller.onRefresh,
        child: fabAnimWrapper(
          child: CustomScrollView(
            controller: _controller.scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              LoadView.sliver(
                source: _controller.topState,
                builder: (_, state) =>
                    _buildAppBar(colorScheme, padding, state),
              ),
              SignalBuilder(
                builder: (_) {
                  final allSortBy = _controller.topicSortByConf.value?.allSortBy
                      ?.where((e) => e.sortBy != null && e.sortName != null)
                      .toList(growable: false);
                  if (allSortBy != null && allSortBy.isNotEmpty) {
                    return SliverPinnedHeader(
                      backgroundColor: colorScheme.surface,
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: 12 + padding.left,
                          top: 6,
                          bottom: 6,
                        ),
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: ToggleButtons(
                            fillColor: colorScheme.secondaryContainer,
                            selectedColor: colorScheme.onSecondaryContainer,
                            constraints: const BoxConstraints(
                              minWidth: 54,
                              minHeight: 24,
                            ),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            borderRadius: const .all(.circular(25)),
                            onPressed: (index) {
                              _controller.onSort(allSortBy[index].sortBy!);
                            },
                            isSelected: allSortBy
                                .map(
                                  (e) => e.sortBy == _controller.sortBy.value,
                                )
                                .toList(),
                            children: allSortBy.map((e) {
                              return Text(
                                e.sortName!,
                                style: const TextStyle(
                                  fontSize: 13,
                                  height: 1,
                                ),
                                strutStyle: const StrutStyle(
                                  height: 1,
                                  leading: 0,
                                  fontSize: 13,
                                ),
                                textScaler: TextScaler.noScaling,
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    );
                  }
                  return const SliverToBoxAdapter();
                },
              ),
              SliverPadding(
                padding: EdgeInsets.only(
                  left: padding.left,
                  right: padding.right,
                  bottom: padding.bottom + 100,
                ),
                sliver: buildPage(
                  SignalBuilder(
                    builder: (_) => _buildBody(_controller.loadingState.value),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      fab: SlideTransition(
        position: fabAnimation,
        child: Padding(
          padding: .only(
            right: kFloatingActionButtonMargin + padding.right,
            bottom: kFloatingActionButtonMargin + padding.bottom,
          ),
          child: FloatingActionButton.extended(
            onPressed: () {
              if (_controller.isLogin) {
                CreateDynPanel.onCreateDyn(
                  context,
                  topic: Pair(
                    first: int.parse(_controller.topicId),
                    second: _controller.topicName,
                  ),
                );
              } else {
                SmartDialog.showToast(
                  tr('pages.dynamics_topic.view.showtoast_14a2c5dc'),
                );
              }
            },
            icon: const Icon(CustomIcons.topic_tag, size: 20),
            label: Text(tr('pages.dynamics_topic.view.text_c66d9aee')),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(
    ColorScheme colorScheme,
    EdgeInsets padding,
    LoadingState<TopDetails?> topState,
  ) {
    return switch (topState) {
      Loading() => const SliverAppBar(),
      Success(
        response: TopDetails(
          topicItem: final topic?,
          topicCreator: final creator,
        ),
      ) =>
        CollapsingAppBar(
          onCollapseDistance: (value) => _controller.appbarOffset = value,
          title: IgnorePointer(child: Text(topic.name)),
          flexibleSpace: Container(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: ResizeImage(
                  width: MediaQuery.widthOf(context).cacheSize(context),
                  const AssetImage(Assets.topicHeader),
                ),
                filterQuality: FilterQuality.low,
                fit: BoxFit.cover,
              ),
            ),
            padding: EdgeInsets.only(
              top: padding.top,
              left: 12 + padding.left,
              right: 12 + padding.right,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: kToolbarHeight,
                  alignment: Alignment.centerLeft,
                  margin: const EdgeInsets.only(left: 45, right: 78),
                  child: creator?.uid == null
                      ? null
                      : PressTarget(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => nav.space(creator.uid),
                          child: Row(
                            spacing: 10,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              PendantAvatar(
                                creator!.face ?? '',
                                size: 28,
                                mid: creator.uid,
                              ),
                              Flexible(
                                child: Text(
                                  creator.name ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                tr('pages.dynamics_topic.view.text_815b9e5c'),
                                style: TextStyle(color: colorScheme.outline),
                              ),
                            ],
                          ),
                        ),
                ),
                Text(
                  topic.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                SelectionText(
                  topic.description ?? '',
                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(
                      tr('pages.dynamics_topic.view.text_1dbe7ca9', [
                        NumUtils.numFormat(topic.view),
                        NumUtils.numFormat(topic.discuss),
                      ]),
                      style: TextStyle(
                        fontSize: 13,
                        color: colorScheme.outline,
                      ),
                    ),
                    const Spacer(),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          width: 1,
                          color: colorScheme.outline.withValues(alpha: 0.2),
                        ),
                        foregroundColor: topic.isLike == true
                            ? null
                            : colorScheme.onSurfaceVariant,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        visualDensity: const VisualDensity(
                          horizontal: -4,
                          vertical: -4,
                        ),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: _controller.onLike,
                      icon: topic.isLike == true
                          ? const Icon(FontAwesomeIcons.solidThumbsUp, size: 13)
                          : const Icon(FontAwesomeIcons.thumbsUp, size: 13),
                      label: CountTransition(
                        value: topic.like,
                        label: NumUtils.numFormat(topic.like),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          width: 1,
                          color: colorScheme.outline.withValues(alpha: 0.2),
                        ),
                        foregroundColor: topic.isFav == true
                            ? null
                            : colorScheme.onSurfaceVariant,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        visualDensity: const .new(horizontal: -4, vertical: -4),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: _controller.onFav,
                      icon: topic.isFav == true
                          ? const Icon(FontAwesomeIcons.solidStar, size: 13)
                          : const Icon(FontAwesomeIcons.star, size: 13),
                      label: CountTransition(
                        value: topic.fav,
                        label: NumUtils.numFormat(topic.fav),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
              ],
            ),
          ),
          actions: [
            IconButton(
              onPressed: () => ShareUtils.shareText(
                '${_controller.topicName} https://m.bilibili.com/topic-detail?topic_id=${_controller.topicId}',
              ),
              // https://www.bilibili.com/v/topic/detail?topic_id=${_controller.topicId}
              icon: const Icon(MdiIcons.share),
            ),
            StaticPopupMenuButton(
              itemBuilder: (context) {
                return [
                  PopupMenuItem<void>(
                    onTap: _controller.onFav,
                    child: Text(
                      tr('pages.dynamics_topic.view.text_3d6a15eb', [
                        topic.isFav == true
                            ? tr('pages.dynamics_topic.view.argument_2cd0f3be')
                            : '',
                      ]),
                    ),
                  ),
                  PopupMenuItem<void>(
                    child: Text(tr('pages.dynamics_topic.view.text_d2433b5a')),
                    onTap: () {
                      if (!_controller.isLogin) {
                        SmartDialog.showToast(
                          tr('pages.dynamics_topic.view.showtoast_14a2c5dc'),
                        );
                        return;
                      }
                      nav.links.web(
                        '${HttpString.baseUrl}/h5/topic-active/topic-report?topic_id=${_controller.topicId}&topic_name=${_controller.topicName}&${webThemeQuery(colorScheme.isDark)}',
                      );
                    },
                  ),
                ];
              },
            ),
            const SizedBox(width: 4),
          ],
        ),
      _ => SliverAppBar(pinned: true, title: Text(_controller.topicName)),
    };
  }

  Widget _buildBody(LoadingState<List<TopicCardItem>?> loadingState) =>
      resultsSliver(
        loadingState,
        onReload: _controller.onReload,
        loading: () => dynSkeleton,
        content: (response) => prefs.read(K.dynamicsWaterfallFlow)
            ? SliverMasonryGrid(
                crossAxisSpacing: 4,
                gridDelegate: dynGridDelegate,
                delegate: SliverChildBuilderDelegate(
                  (context, index) => _itemBuilder(response, index),
                  childCount: response.length,
                ),
              )
            : SliverList.builder(
                itemBuilder: (context, index) => _itemBuilder(response, index),
                itemCount: response.length,
              ),
      );

  Widget _itemBuilder(List<TopicCardItem> list, int index) {
    if (index == list.length - 1) {
      _controller.onLoadMore();
    }

    final item = list[index];

    if (item.dynamicCardItem case final dynamicCardItem?) {
      return DynamicPanel(item: dynamicCardItem);
    }

    if (item.foldCardItem case final foldCardItem?) {
      return _buildFoldItem(item, foldCardItem);
    }

    return Text(
      item.topicType ?? tr('pages.dynamics_topic.view.text_d9eb253e'),
    );
  }

  Widget _buildFoldItem(TopicCardItem anchor, FoldCardItem item) {
    return Padding(
      padding: const .only(top: 12),
      child: Material(
        color: colorScheme.outline.withValues(alpha: .05),
        child: InkWell(
          onTap: () => _controller.topicFold(anchor),
          child: Padding(
            padding: const .symmetric(vertical: 10),
            child: Row(
              mainAxisSize: .min,
              mainAxisAlignment: .center,
              children: [
                Flexible(child: Text(item.foldDesc ?? '')),
                const Icon(Icons.keyboard_arrow_right, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
