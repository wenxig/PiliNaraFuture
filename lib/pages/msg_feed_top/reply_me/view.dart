import 'package:material_ui/material_ui.dart' hide ListTile;

import 'package:pilinarafuture/common/skeleton/msg_feed_top.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/flutter/list_tile.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/motion/pages.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/app/im/v1.pbenum.dart'
    show IMSettingType;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/msg/msg_reply/item.dart';
import 'package:pilinarafuture/pages/msg_feed_top/reply_me/controller.dart';
import 'package:pilinarafuture/pages/whisper_settings/view.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

class ReplyMePage extends StatefulWidget {
  const ReplyMePage({super.key});

  @override
  State<ReplyMePage> createState() => _ReplyMePageState();
}

class _ReplyMePageState extends State<ReplyMePage> with ModelOwner {
  late final _replyMeController = own(ReplyMeController());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.msg_feed_top.reply_me.view.text_44e50567')),
        actions: [
          IconButton(
            onPressed: () => openPage<void>(
              context,
              (_) => const WhisperSettingsPage(
                imSettingType: IMSettingType.SETTING_TYPE_OLD_REPLY_ME,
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
        onRefresh: _replyMeController.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
              ),
              sliver: LoadView.sliver(
                source: _replyMeController.loadingState,
                builder: (_, state) => _buildBody(theme, state),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<MsgReplyItem>?> loadingState,
  ) {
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
        if (response != null && response.isNotEmpty) {
          final divider = Divider(
            indent: 72,
            endIndent: 20,
            height: 6,
            color: Colors.grey.withValues(alpha: 0.1),
          );
          return SliverList.separated(
            itemCount: response.length,
            itemBuilder: (context, int index) {
              if (index == response.length - 1) {
                _replyMeController.onLoadMore();
              }

              MsgReplyItem item = response[index];

              void onLongPress() => showConfirmDialog(
                context: context,
                title: Text(
                  tr('pages.msg_feed_top.reply_me.view.text_a05abc4a'),
                ),
                onConfirm: () => _replyMeController.onRemove(item.id, index),
              );

              return ListTile(
                safeArea: true,
                onTap: () {
                  String? nativeUri = item.item?.nativeUri;
                  if (nativeUri == null ||
                      nativeUri.isEmpty ||
                      nativeUri.startsWith('?')) {
                    return;
                  }
                  nav.links.routeUrl(
                    nativeUri,
                    businessId: item.item?.businessId,
                    oid: item.item?.subjectId,
                  );
                },
                onLongPress: onLongPress,
                onSecondaryTap: PlatformUtils.isMobile ? null : onLongPress,
                leading: PressTarget(
                  onTap: () => nav.space(item.user?.mid),
                  child: PendantAvatar(
                    item.user?.avatar,
                    size: 45,
                    mid: item.user?.mid,
                  ),
                ),
                title: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: "${item.user?.nickname}",
                        style: theme.textTheme.titleSmall!.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                      if (item.isMulti == 1)
                        TextSpan(
                          text: tr(
                            'pages.msg_feed_top.reply_me.view.text_6a9e77cb',
                          ),
                          style: theme.textTheme.titleSmall!.copyWith(
                            fontSize: 12,
                          ),
                        ),
                      TextSpan(
                        text: tr(
                          'pages.msg_feed_top.reply_me.view.text_00039260',
                          [item.item?.business, item.counts],
                        ),
                        style: theme.textTheme.titleSmall!.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 4),
                    Text(
                      item.item?.sourceContent ?? "",
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 4),
                    if (item.item?.targetReplyContent != null &&
                        item.item?.targetReplyContent != "")
                      Text(
                        "| ${item.item?.targetReplyContent}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium!.copyWith(
                          color: theme.colorScheme.outline,
                          height: 1.5,
                        ),
                      ),
                    if (item.item?.rootReplyContent != null &&
                        item.item?.rootReplyContent != "")
                      Text(
                        " | ${item.item?.rootReplyContent}",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium!.copyWith(
                          color: theme.colorScheme.outline,
                          height: 1.5,
                        ),
                      ),
                    Text(
                      DateFormatUtils.dateFormat(item.replyTime),
                      style: theme.textTheme.bodyMedium!.copyWith(
                        fontSize: 13,
                        color: theme.colorScheme.outline,
                      ),
                    ),
                  ],
                ),
              );
            },
            separatorBuilder: (context, index) => divider,
          );
        }
        return HttpError(onReload: _replyMeController.onReload);
      case Failure(:final errMsg):
        return HttpError(errMsg: errMsg, onReload: _replyMeController.onReload);
    }
  }
}
