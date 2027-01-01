import 'package:material_ui/material_ui.dart' hide ListTile;

import 'package:pilinarafuture/common/skeleton/msg_feed_top.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/video_card/cover_flight.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/domain/tuples.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pbenum.dart'
    show IMSettingType;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/item.dart';
import 'package:pilinarafuture/pages/msg_feed_top/like_me/controller.dart';
import 'package:pilinarafuture/pages/whisper_settings/view.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/msg-like-detail/input.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

class LikeMePage extends StatefulWidget {
  const LikeMePage({super.key});

  @override
  State<LikeMePage> createState() => _LikeMePageState();
}

class _LikeMePageState extends State<LikeMePage> with ModelOwner {
  late final LikeMeController _likeMeController = own(LikeMeController());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.msg_feed_top.like_me.view.text_612b3dbf')),
        actions: [
          IconButton(
            onPressed: () => openPage<void>(
              context,
              (_) => const WhisperSettingsPage(
                imSettingType: IMSettingType.SETTING_TYPE_OLD_RECEIVE_LIKE,
              ),
            ),
            icon: Icon(
              size: 20,
              Icons.settings,
              color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
            ),
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: refreshIndicator(
        onRefresh: _likeMeController.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
              ),
              sliver: LoadView.sliver(
                source: _likeMeController.loadingState,
                builder: (_, state) => _buildBody(theme, state),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(ThemeData theme, LoadingState loadingState) {
    switch (loadingState) {
      case Loading():
        return const SliverPrototypeExtentList(
          prototypeItem: MsgFeedTopSkeleton(),
          delegate: SliverSingleChildDelegate(
            count: 12,
            child: MsgFeedTopSkeleton(),
          ),
        );
      case Success(:final response):
        final divider = Divider(
          indent: 72,
          endIndent: 20,
          height: 6,
          color: Colors.grey.withValues(alpha: 0.1),
        );
        return Builder(
          builder: (context) {
            Pair<List<MsgLikeItem>, List<MsgLikeItem>> pair = response;
            List<MsgLikeItem> latest = pair.first;
            List<MsgLikeItem> total = pair.second;
            if (latest.isNotEmpty || total.isNotEmpty) {
              return SliverMainAxisGroup(
                slivers: [
                  if (latest.isNotEmpty) ...[
                    _buildHeader(theme, '最新'),
                    SliverList.separated(
                      itemBuilder: (context, index) {
                        if (total.isEmpty && index == latest.length - 1) {
                          _likeMeController.onLoadMore();
                        }
                        return _buildItem(context, theme, latest[index], (id) {
                          _likeMeController.onRemove(id, index, true);
                        });
                      },
                      itemCount: latest.length,
                      separatorBuilder: (context, index) => divider,
                    ),
                  ],
                  if (total.isNotEmpty) ...[
                    _buildHeader(theme, '累计'),
                    SliverList.separated(
                      itemBuilder: (context, index) {
                        if (index == total.length - 1) {
                          _likeMeController.onLoadMore();
                        }
                        return _buildItem(context, theme, total[index], (id) {
                          _likeMeController.onRemove(id, index, false);
                        });
                      },
                      itemCount: total.length,
                      separatorBuilder: (context, index) => divider,
                    ),
                  ],
                ],
              );
            }
            return HttpError(onReload: _likeMeController.onReload);
          },
        );
      case Failure(:final errMsg):
        return HttpError(errMsg: errMsg, onReload: _likeMeController.onReload);
    }
  }

  Widget _buildHeader(ThemeData theme, String title) {
    return SliverSafeArea(
      top: false,
      bottom: false,
      sliver: SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.only(left: 16),
          child: Text(
            title,
            style: theme.textTheme.labelLarge!.copyWith(
              color: theme.colorScheme.secondary,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildItem(
    BuildContext context,
    ThemeData theme,
    MsgLikeItem item,
    ValueChanged<int?> onRemove,
  ) {
    final firstUser = item.users!.first;
    Widget avatar;
    if (item.users!.length == 1) {
      avatar = PressTarget(
        onTap: () => nav.space(firstUser.mid),
        child: PendantAvatar(
          firstUser.avatar,
          size: 45,
          mid: firstUser.mid,
        ),
      );
    } else {
      avatar = SizedBox(
        width: 45,
        height: 45,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            for (var j = 0; j < item.users!.length && j < 4; j++) ...[
              Positioned(
                left: 15.0 * (j % 2),
                top: 15.0 * (j ~/ 2),
                child: PendantAvatar(
                  item.users![j].avatar,
                  size: 30,
                  mid: item.users![j].mid,
                ),
              ),
            ],
          ],
        ),
      );
    }
    void onLongPress() => showAppDialog(
      context: context,
      builder: (context) {
        final isNotice = item.noticeState == 0;
        return SimpleDialog(
          clipBehavior: Clip.hardEdge,
          contentPadding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            DialogOption(
              onPressed: () {
                finishRoute(context);
                showConfirmDialog(
                  context: context,
                  title: Text(
                    tr('pages.msg_feed_top.like_me.view.text_2f9daa82'),
                  ),
                  content: Text(
                    tr('pages.msg_feed_top.like_me.view.text_ee964aee'),
                  ),
                  onConfirm: () => onRemove(item.id),
                );
              },
              child: Text(
                tr('pages.msg_feed_top.like_me.view.text_2f9daa82'),
                style: const TextStyle(fontSize: 14),
              ),
            ),
            DialogOption(
              onPressed: () {
                finishRoute(context);
                if (isNotice) {
                  showConfirmDialog(
                    context: context,
                    title: Text(
                      tr('pages.msg_feed_top.like_me.view.text_f958b7dd'),
                    ),
                    content: Text(
                      tr('pages.msg_feed_top.like_me.view.text_67c4f839'),
                    ),
                    onConfirm: () =>
                        _likeMeController.onSetNotice(item, isNotice),
                  );
                } else {
                  _likeMeController.onSetNotice(item, isNotice);
                }
              },
              child: Text(
                isNotice
                    ? tr('pages.msg_feed_top.like_me.view.text_f958b7dd')
                    : tr('pages.msg_feed_top.like_me.view.text_ad09ee6e'),
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        );
      },
    );
    final flight = VideoCardFlight(context, item.item?.image);
    return ListTile(
      safeArea: true,
      onTap: flight.tap(() {
        String? nativeUri = item.item?.nativeUri;
        bool isInvalid =
            nativeUri == null || nativeUri.isEmpty || nativeUri.startsWith('?');
        if (item.counts! > 1) {
          nav.push(
            msgLikeDetailTarget((
              cardId: item.id!.toString(),
              uri: isInvalid ? null : nativeUri,
              counts: item.counts!,
            )),
          );
          return;
        }
        if (isInvalid) {
          return;
        }
        nav.links.routeUrl(nativeUri);
      }),
      onLongPress: onLongPress,
      onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
      leading: avatar,
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: firstUser.nickname,
              style: theme.textTheme.titleSmall!.copyWith(
                height: 1.5,
                color: theme.colorScheme.primary,
              ),
            ),
            if (item.counts! > 1)
              TextSpan(
                text: tr('pages.msg_feed_top.like_me.view.text_11bf115f', [
                  item.counts,
                ]),
                style: theme.textTheme.titleSmall!.copyWith(
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            TextSpan(
              text: tr('pages.msg_feed_top.like_me.view.text_017bfcfc', [
                item.item?.business,
              ]),
              style: theme.textTheme.titleSmall!.copyWith(
                height: 1.5,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.item?.title?.isNotEmpty == true) ...[
            const SizedBox(height: 4),
            Text(
              item.item!.title!,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium!.copyWith(
                color: theme.colorScheme.outline,
                height: 1.5,
              ),
            ),
          ],
          const SizedBox(height: 4),
          Text(
            DateFormatUtils.dateFormat(item.likeTime),
            style: theme.textTheme.bodyMedium!.copyWith(
              fontSize: 13,
              color: theme.colorScheme.outline,
            ),
          ),
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (item.item?.image?.isNotEmpty == true)
            flight.cover(
              NetworkImgLayer(
                width: 45,
                height: 45,
                src: item.item!.image,
                borderRadius: const BorderRadius.all(Radius.circular(8)),
              ),
            ),
          if (item.noticeState == 1) ...[
            if (item.item?.image?.isNotEmpty == true) const SizedBox(width: 4),
            Icon(
              size: 18,
              Icons.notifications_off,
              color: theme.colorScheme.outline,
            ),
          ],
        ],
      ),
    );
  }
}
