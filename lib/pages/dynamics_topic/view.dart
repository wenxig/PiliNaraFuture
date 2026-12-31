import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:get/get.dart';
import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';
import 'package:pilinarafuture/common/widgets/dynamic_sliver_app_bar/dynamic_sliver_app_bar.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_pinned_header.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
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
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:pilinarafuture/utils/waterfall.dart';

class DynTopicPage extends StatefulWidget {
  const DynTopicPage({super.key, required this.id, this.name});
  final String id;
  final String? name;

  @override
  State<DynTopicPage> createState() => _DynTopicPageState();
}

class _DynTopicPageState extends State<DynTopicPage>
    with DynMixin, SingleTickerProviderStateMixin, BaseFabMixin, FabMixin {
  late EdgeInsets padding;
  late ColorScheme colorScheme;
  late final DynTopicController _controller = Get.put(
    DynTopicController(widget.id, widget.name),
    tag: Utils.generateRandomString(8),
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
      body: refreshIndicator(
        onRefresh: _controller.onRefresh,
        child: fabAnimWrapper(
          child: CustomScrollView(
            controller: _controller.scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SignalBuilder(
                builder: (_) => _buildAppBar(
                  colorScheme,
                  padding,
                  _controller.topState.value,
                ),
              ),
              SignalBuilder(
                builder: (_) {
                  final allSortBy =
                      _controller.topicSortByConf.value?.allSortBy;
                  if (allSortBy != null && allSortBy.isNotEmpty) {
                    return SliverPinnedHeader(
                      backgroundColor: colorScheme.surface,
                      child: Padding(
                        padding: EdgeInsets.only(
                          left: 12 + padding.left,
                          top: 6,
                          bottom: 6,
                        ),
                        child: Builder(
                          builder: (context) {
                            return ToggleButtons(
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
                                (context as Element).markNeedsBuild();
                              },
                              isSelected: allSortBy
                                  .map((e) => e.sortBy == _controller.sortBy)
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
                            );
                          },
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
      Success(:final response) when response != null => DynamicSliverAppBar.medium(
        onPerformLayout: (value) => _controller.appbarOffset =
            value.height - kToolbarHeight - padding.top,
        title: IgnorePointer(child: Text(response.topicItem!.name)),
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
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => nav.space(response.topicCreator!.uid),
                  child: Row(
                    spacing: 10,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      PendantAvatar(
                        response.topicCreator!.face!,
                        size: 28,
                        mid: response.topicCreator!.uid,
                      ),
                      Flexible(
                        child: Text(
                          response.topicCreator!.name!,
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
                response.topicItem!.name,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              SelectionText(
                response.topicItem!.description!,
                style: TextStyle(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text(
                    tr('pages.dynamics_topic.view.text_1dbe7ca9', [
                      NumUtils.numFormat(response.topicItem!.view),
                      NumUtils.numFormat(response.topicItem!.discuss),
                    ]),
                    style: TextStyle(fontSize: 13, color: colorScheme.outline),
                  ),
                  const Spacer(),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        width: 1,
                        color: colorScheme.outline.withValues(alpha: 0.2),
                      ),
                      foregroundColor: _controller.isLike.value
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
                    icon: _controller.isLike.value
                        ? const Icon(FontAwesomeIcons.solidThumbsUp, size: 13)
                        : const Icon(FontAwesomeIcons.thumbsUp, size: 13),
                    label: Text(
                      NumUtils.numFormat(response.topicItem!.like),
                      style: const TextStyle(fontSize: 13),
                      textScaler: TextScaler.noScaling,
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        width: 1,
                        color: colorScheme.outline.withValues(alpha: 0.2),
                      ),
                      foregroundColor: _controller.isFav.value
                          ? null
                          : colorScheme.onSurfaceVariant,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      visualDensity: const .new(horizontal: -4, vertical: -4),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: _controller.onFav,
                    icon: _controller.isFav.value
                        ? const Icon(FontAwesomeIcons.solidStar, size: 13)
                        : const Icon(FontAwesomeIcons.star, size: 13),
                    label: Text(
                      NumUtils.numFormat(response.topicItem!.fav),
                      style: const TextStyle(fontSize: 13),
                      textScaler: TextScaler.noScaling,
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
                PopupMenuItem(
                  onTap: _controller.onFav,
                  child: Text(
                    tr('pages.dynamics_topic.view.text_3d6a15eb', [
                      _controller.isFav.value
                          ? tr('pages.dynamics_topic.view.argument_2cd0f3be')
                          : '',
                    ]),
                  ),
                ),
                PopupMenuItem(
                  child: Text(tr('pages.dynamics_topic.view.text_d2433b5a')),
                  onTap: () {
                    if (!_controller.isLogin) {
                      SmartDialog.showToast(
                        tr('pages.dynamics_topic.view.showtoast_14a2c5dc'),
                      );
                      return;
                    }
                    PageUtils.inAppWebview(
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

  Widget _buildBody(LoadingState<List<TopicCardItem>?> loadingState) {
    return switch (loadingState) {
      Loading() => dynSkeleton,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? Pref.dynamicsWaterfallFlow
                  ? SliverMasonryGrid(
                      crossAxisSpacing: 4,
                      gridDelegate: dynGridDelegate,
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _itemBuilder(response, index),
                        childCount: response.length,
                      ),
                    )
                  : SliverList.builder(
                      itemBuilder: (context, index) =>
                          _itemBuilder(response, index),
                      itemCount: response.length,
                    )
            : HttpError(onReload: _controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: _controller.onReload,
      ),
    };
  }

  Widget _itemBuilder(List<TopicCardItem> list, int index) {
    if (index == list.length - 1) {
      _controller.onLoadMore();
    }

    final item = list[index];

    if (item.dynamicCardItem case final dynamicCardItem?) {
      return DynamicPanel(item: dynamicCardItem);
    }

    if (item.foldCardItem case final foldCardItem?) {
      return _buildFoldItem(foldCardItem);
    }

    return Text(
      item.topicType ?? tr('pages.dynamics_topic.view.text_d9eb253e'),
    );
  }

  Widget _buildFoldItem(FoldCardItem item) {
    return Padding(
      padding: const .only(top: 12),
      child: Material(
        color: colorScheme.outline.withValues(alpha: .05),
        child: InkWell(
          onTap: _controller.topicFold,
          child: Padding(
            padding: const .symmetric(vertical: 10),
            child: Row(
              mainAxisSize: .min,
              mainAxisAlignment: .center,
              children: [
                Text(item.foldDesc!),
                const Icon(Icons.keyboard_arrow_right, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
