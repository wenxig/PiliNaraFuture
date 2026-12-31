import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/app_motion.dart';
import 'package:pilinarafuture/common/widgets/button/icon_button.dart';
import 'package:pilinarafuture/common/widgets/flutter/pop_scope.dart';
import 'package:pilinarafuture/common/widgets/flutter/popup_menu.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/features/favorites/domain/resource_order.dart';
import 'package:pilinarafuture/features/favorites/presentation/privacy.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/fav_order_type.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/data.dart';
import 'package:pilinarafuture/models_new/fav/fav_detail/media.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';
import 'package:pilinarafuture/pages/common/page_order/page_order_btn_mixin.dart';
import 'package:pilinarafuture/pages/dynamics_repost/view.dart';
import 'package:pilinarafuture/pages/fav_detail/controller.dart';
import 'package:pilinarafuture/pages/fav_detail/widget/fav_video_card.dart';
import 'package:pilinarafuture/presentation/order_page.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/fav-search/input.dart';
import 'package:pilinarafuture/utils/grid.dart';
import 'package:pilinarafuture/utils/request_utils.dart';
import 'package:pilinarafuture/utils/share_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class FavDetailPage extends StatefulWidget {
  const FavDetailPage({super.key, required this.id, this.heroTag});
  final int id;
  final String? heroTag;

  @override
  State<FavDetailPage> createState() => _FavDetailPageState();
}

class _FavDetailPageState extends State<FavDetailPage>
    with
        GridMixin,
        PageOrderBtnMixin<FavDetailPage, FavDetailData, FavDetailItemModel> {
  @override
  late final FavDetailController controller;
  late String mediaId;

  @override
  void initState() {
    super.initState();
    mediaId = widget.id.toString();
    controller = Get.put(
      FavDetailController(
        widget.id,
        widget.heroTag ?? Utils.makeHeroTag(mediaId),
      ),
      tag: Utils.makeHeroTag(mediaId),
    );
  }

  late EdgeInsets padding;

  Future<void> _sort() async {
    final rows = controller.loadingState.peek().dataOrNull;
    if (rows == null || rows.isEmpty) return;
    final folder = controller.folderInfo.peek();
    if (folder.mediaCount > 1000) {
      SmartDialog.showToast(
        tr('pages.fav_detail.controller.showtoast_33293030'),
      );
      return;
    }
    final order = await editOrder<FavDetailItemModel>(
      context,
      title: tr('pages.fav_sort.view.text_82bb152f', [folder.title]),
      items: rows,
      identity: resourceKey,
      row: (_, item, _) =>
          SizedBox(height: 110, child: FavVideoCardH(item: item)),
      loadMore: () async {
        if (!mounted || controller.isEnd) return null;
        await controller.onLoadMore();
        return mounted ? controller.loadingState.peek().dataOrNull : null;
      },
      active: () =>
          mounted && identical(activeAccounts.main, controller.account),
      save: (draft) => FavHttp.sortFav(
        mediaId: controller.mediaId,
        sort: resourceOrder(draft),
      ),
    );
    if (!mounted || order == null) return;
    controller.loadingState.value = Success(order);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    padding = MediaQuery.viewPaddingOf(context);
    return SignalBuilder(
      builder: (_) {
        final enableMultiSelect = controller.enableMultiSelect.value;
        return popScope(
          canPop: !enableMultiSelect,
          onPopInvokedWithResult: (didPop, result) {
            if (enableMultiSelect) {
              controller.handleSelect();
            }
          },
          child: SimpleScaffold(
            fab: Padding(
              padding: .only(
                right: kFloatingActionButtonMargin + padding.right,
                bottom: kFloatingActionButtonMargin + padding.bottom,
              ),
              child: SignalBuilder(
                builder: (_) => controller.folderInfo.value.mediaCount > 0
                    ? AnimatedSlide(
                        curve: AppMotion.out,
                        offset: controller.isPlayAll.value
                            ? Offset.zero
                            : const Offset(0.75, 0),
                        duration: const Duration(milliseconds: 120),
                        child: GestureDetector(
                          onHorizontalDragDown: (details) =>
                              controller.dx = details.localPosition.dx,
                          onHorizontalDragStart: (details) =>
                              controller.setIsPlayAll(
                                details.localPosition.dx < controller.dx,
                              ),
                          child: FloatingActionButton.extended(
                            onPressed: () {
                              if (controller.isPlayAll.value) {
                                controller.toViewPlayAll();
                              } else {
                                controller.setIsPlayAll(true);
                              }
                            },
                            label: Text(
                              tr('pages.fav_detail.view.text_6e6523fc'),
                            ),
                            icon: const Icon(Icons.playlist_play),
                          ),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            body: refreshIndicator(
              onRefresh: controller.onRefresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                controller: controller.scrollController,
                slivers: [
                  _buildHeader(enableMultiSelect, theme),
                  SliverPadding(
                    padding: EdgeInsets.only(
                      left: padding.left,
                      right: padding.right,
                      bottom: padding.bottom + 100,
                    ),
                    sliver: SignalBuilder(
                      builder: (_) => _buildBody(
                        enableMultiSelect,
                        theme,
                        controller.loadingState.value,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(bool enableMultiSelect, ThemeData theme) {
    return SliverAppBar.medium(
      leadingWidth: enableMultiSelect ? 125 : null,
      leading: enableMultiSelect
          ? Row(
              mainAxisSize: .min,
              children: [
                IconButton(
                  tooltip: tr('pages.fav_detail.view.tooltip_2cd0f3be'),
                  onPressed: controller.handleSelect,
                  icon: const Icon(Icons.close_outlined),
                ),
                SignalBuilder(
                  builder: (_) {
                    return Text(
                      tr('pages.fav_detail.view.text_9ca731a4', [
                        controller.checkedCount,
                      ]),
                      style: const TextStyle(fontSize: 15),
                    );
                  },
                ),
              ],
            )
          : null,
      expandedHeight: kToolbarHeight + 127,
      pinned: true,
      title: enableMultiSelect
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.folderInfo.value.title,
                  style: theme.textTheme.titleMedium,
                ),
                Text(
                  tr('pages.fav_detail.view.text_7747a9be', [
                    controller.folderInfo.value.mediaCount,
                  ]),
                  style: theme.textTheme.labelMedium,
                ),
              ],
            ),
      actions: enableMultiSelect ? _selectActions(theme) : _actions(theme),
      flexibleSpace: _flexibleSpace(theme),
    );
  }

  List<Widget> _actions(ThemeData theme) {
    return [
      IconButton(
        tooltip: tr('pages.fav_detail.view.tooltip_44ce7ae9'),
        onPressed: () {
          final folderInfo = controller.folderInfo.value;
          nav.push(
            favSearchTarget((
              type: 0,
              mediaId: int.parse(mediaId),
              title: folderInfo.title,
              count: folderInfo.mediaCount,
              isOwner: controller.isOwner,
            )),
          );
        },
        icon: const Icon(Icons.search_outlined),
      ),
      SignalBuilder(
        builder: (_) {
          final attr = controller.folderInfo.value.attr;
          return attr == -1 || !FolderAccess(attr).isPublic
              ? const SizedBox.shrink()
              : IconButton(
                  iconSize: 22,
                  tooltip: tr('pages.fav_detail.view.tooltip_7e564575'),
                  onPressed: () => ShareUtils.shareText(
                    'https://www.bilibili.com/medialist/detail/ml${controller.mediaId}',
                  ),
                  icon: const Icon(Icons.share),
                );
        },
      ),
      pageOrderBtn,
      SignalBuilder(
        builder: (_) {
          return StaticPopupMenuButton<FavOrderType>(
            icon: const Icon(Icons.sort),
            initialValue: controller.order.value,
            tooltip: tr('pages.fav_detail.view.tooltip_1ce6b1d7'),
            onSelected: (value) => controller
              ..order.value = value
              ..onReload(),
            itemBuilder: (context) => FavOrderType.values
                .map((e) => PopupMenuItem(value: e, child: Text(e.label)))
                .toList(),
          );
        },
      ),
      if (controller.account.isLogin)
        StaticPopupMenuButton(
          icon: const Icon(Icons.more_vert),
          itemBuilder: (context) {
            final isOwner = controller.isOwner;
            final folderInfo = controller.folderInfo.value;
            return [
              if (isOwner) ...[
                PopupMenuItem(
                  onTap: _sort,
                  child: Text(tr('pages.fav_detail.view.text_a96c9a85')),
                ),
                PopupMenuItem(
                  onTap: () => nav
                      .open(RouteId.createFav, parameters: {'mediaId': mediaId})
                      ?.then((res) {
                        if (res is FavFolderInfo) {
                          controller.folderInfo.value = res;
                        }
                      }),
                  child: Text(tr('pages.fav_detail.view.text_18fb6dcc')),
                ),
              ] else
                PopupMenuItem(
                  onTap: () => controller.onFav(folderInfo.favState == 1),
                  child: Text(
                    tr('pages.fav_detail.view.text_3d6a15eb', [
                      folderInfo.favState == 1
                          ? tr('pages.fav_detail.view.argument_2cd0f3be')
                          : '',
                    ]),
                  ),
                ),
              if (FolderAccess(folderInfo.attr).isPublic)
                PopupMenuItem(
                  onTap: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    useSafeArea: true,
                    enableDrag: false,
                    builder: (context) => RepostPanel(
                      rid: controller.mediaId,
                      dynType: 4300,
                      pic: folderInfo.cover,
                      title: folderInfo.title,
                      uname: folderInfo.upper?.name,
                    ),
                  ),
                  child: Text(tr('pages.fav_detail.view.text_d8216c17')),
                ),
              if (isOwner) ...<PopupMenuEntry>[
                PopupMenuItem(
                  onTap: controller.cleanFav,
                  child: Text(tr('pages.fav_detail.view.text_1a482918')),
                ),
                if (!FolderAccess(folderInfo.attr).isDefault) ...[
                  const PopupMenuDivider(height: 12),
                  PopupMenuItem(
                    onTap: () => showConfirmDialog(
                      context: context,
                      title: Text(tr('pages.fav_detail.view.text_d9850519')),
                      onConfirm: () =>
                          FavHttp.deleteFolder(mediaIds: mediaId).then((res) {
                            if (res.isSuccess) {
                              SmartDialog.showToast(
                                tr('pages.fav_detail.view.showtoast_5223f91b'),
                              );
                              Get.back(result: true);
                            } else {
                              res.toast();
                            }
                          }),
                    ),
                    child: Text(
                      tr('pages.fav_detail.view.text_2f9daa82'),
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                ],
              ],
            ];
          },
        ),
      const SizedBox(width: 10),
    ];
  }

  List<Widget> _selectActions(ThemeData theme) {
    final btnStyle = TextButton.styleFrom(visualDensity: .compact);
    final textStyle = TextStyle(color: theme.colorScheme.onSurfaceVariant);
    return [
      TextButton(
        style: btnStyle,
        onPressed: () => controller.handleSelect(checked: true),
        child: Text(tr('pages.fav_detail.view.text_3a5040b6')),
      ),
      TextButton(
        style: btnStyle,
        onPressed: () => RequestUtils.onCopyOrMove<FavDetailItemModel>(
          context: context,
          isCopy: true,
          ctr: controller,
          mediaId: controller.mediaId,
          mid: controller.account.mid,
        ),
        child: Text(
          tr('pages.fav_detail.view.text_63d90d97'),
          style: textStyle,
        ),
      ),
      TextButton(
        style: btnStyle,
        onPressed: () => RequestUtils.onCopyOrMove<FavDetailItemModel>(
          context: context,
          isCopy: false,
          ctr: controller,
          mediaId: controller.mediaId,
          mid: controller.account.mid,
        ),
        child: Text(
          tr('pages.fav_detail.view.text_fc6bb436'),
          style: textStyle,
        ),
      ),
      TextButton(
        style: btnStyle,
        onPressed: controller.onRemove,
        child: Text(
          tr('pages.fav_detail.view.text_2f9daa82'),
          style: TextStyle(color: theme.colorScheme.error),
        ),
      ),
      const SizedBox(width: 10),
    ];
  }

  Widget _flexibleSpace(ThemeData theme) {
    final style = TextStyle(
      height: 1,
      fontSize: 12.5,
      color: theme.colorScheme.outline,
    );
    return FlexibleSpaceBar(
      background: Padding(
        padding: EdgeInsets.only(
          top: kToolbarHeight + padding.top + 10,
          left: 12 + padding.left,
          right: 12,
          bottom: 7,
        ),
        child: SizedBox(
          height: 110,
          child: SignalBuilder(
            builder: (_) {
              final folderInfo = controller.folderInfo.value;
              return Row(
                spacing: 12,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Hero(
                        tag: controller.heroTag,
                        child: NetworkImgLayer(
                          width: 176,
                          height: 110,
                          src: folderInfo.cover,
                        ),
                      ),
                      Positioned(
                        right: 6,
                        top: 6,
                        child: SignalBuilder(
                          builder: (_) {
                            if (controller.isOwner ||
                                controller.loadingState.value is! Success) {
                              return const SizedBox.shrink();
                            }
                            bool isFav = folderInfo.favState == 1;
                            return iconButton(
                              size: 28,
                              iconSize: 18,
                              tooltip: tr(
                                'pages.fav_detail.view.tooltip_3d6a15eb',
                                [
                                  isFav
                                      ? tr(
                                          'pages.fav_detail.view.argument_2cd0f3be',
                                        )
                                      : '',
                                ],
                              ),
                              onPressed: () => controller.onFav(isFav),
                              icon: isFav
                                  ? const Icon(Icons.favorite)
                                  : const Icon(Icons.favorite_border),
                              bgColor: isFav
                                  ? theme.colorScheme.secondaryContainer
                                  : theme.colorScheme.onInverseSurface,
                              iconColor: isFav
                                  ? theme.colorScheme.onSecondaryContainer
                                  : theme.colorScheme.onSurfaceVariant,
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  if (folderInfo.title.isNotEmpty)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              folderInfo.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: theme.textTheme.titleMedium!.fontSize,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => nav.space(folderInfo.upper!.mid),
                            child: Text(
                              folderInfo.upper!.name!,
                              style: TextStyle(
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (folderInfo.intro?.isNotEmpty == true) ...[
                            Text(
                              folderInfo.intro!,
                              style: style,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            tr('pages.fav_detail.view.text_1bcd45dd', [
                              folderInfo.mediaCount,
                              folderPrivacy(folderInfo.attr),
                            ]),
                            style: style,
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    bool enableMultiSelect,
    ThemeData theme,
    LoadingState<List<FavDetailItemModel>?> loadingState,
  ) {
    return switch (loadingState) {
      Loading() => gridSkeleton,
      Success(:final response) =>
        response != null && response.isNotEmpty
            ? SliverGrid.builder(
                gridDelegate: gridDelegate,
                itemBuilder: (context, index) {
                  if (index == response.length) {
                    controller.onLoadMore();
                    return Container(
                      height: 60,
                      alignment: Alignment.center,
                      child: Text(
                        controller.isEnd
                            ? tr('pages.fav_detail.view.text_cbbea4cf')
                            : tr('pages.fav_detail.view.text_9dc0825f'),
                        style: TextStyle(
                          color: theme.colorScheme.outline,
                          fontSize: 13,
                        ),
                      ),
                    );
                  }
                  FavDetailItemModel item = response[index];
                  return FavVideoCardH(
                    item: item,
                    index: index,
                    ctr: controller,
                  );
                },
                itemCount: response.length + 1,
              )
            : HttpError(onReload: controller.onReload),
      Failure(:final errMsg) => HttpError(
        errMsg: errMsg,
        onReload: controller.onReload,
      ),
    };
  }
}
