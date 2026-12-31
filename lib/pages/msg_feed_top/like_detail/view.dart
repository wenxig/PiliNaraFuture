import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/msg_feed_top.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/msg/msg_like_detail/card.dart';
import 'package:pilinarafuture/models_new/msg/msg_like_detail/item.dart';
import 'package:pilinarafuture/pages/msg_feed_top/like_detail/controller.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/msg-like-detail/input.dart';
import 'package:pilinarafuture/utils/app_scheme.dart';
import 'package:pilinarafuture/utils/date_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class LikeDetailPage extends StatefulWidget {
  final LikeDetail input;

  const LikeDetailPage({required this.input, super.key});

  @override
  State<LikeDetailPage> createState() => _LikeDetailPageState();
}

class _LikeDetailPageState extends State<LikeDetailPage> {
  late final LikeDetailController _controller = Get.put(
    LikeDetailController(widget.input),
    tag: Utils.generateRandomString(8),
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SimpleScaffold(
      appBar: AppBar(
        title: Text(tr('pages.msg_feed_top.like_detail.view.text_1a11d442')),
      ),
      body: refreshIndicator(
        onRefresh: _controller.onRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverPadding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
              ),
              sliver: SignalBuilder(
                builder: (_) =>
                    _buildBody(theme, _controller.loadingState.value),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<MsgLikeDetailItem>?> loadingState,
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
        final divider = Divider(
          indent: 72,
          endIndent: 20,
          height: 6,
          color: Colors.grey.withValues(alpha: 0.1),
        );
        return SliverMainAxisGroup(
          slivers: [
            if (_controller.card != null) ...[
              _buildCard(_controller.card!),
              SliverToBoxAdapter(
                child: Divider(
                  height: 1,
                  color: Colors.grey.withValues(alpha: 0.1),
                ),
              ),
            ],
            SliverList.separated(
              itemCount: response!.length,
              itemBuilder: (context, index) {
                if (index == response.length - 1) {
                  _controller.onLoadMore();
                }
                return _buildItem(theme, response[index]);
              },
              separatorBuilder: (context, index) => divider,
            ),
          ],
        );
      case Failure(:final errMsg):
        return HttpError(errMsg: errMsg, onReload: _controller.onReload);
    }
  }

  Widget _buildCard(MsgLikeDetailCard card) {
    return SliverToBoxAdapter(
      child: ListTile(
        onTap: () {
          if (_controller.uri != null) {
            PiliScheme.routePushFromUrl(_controller.uri!);
          }
        },
        title: Text('${card.business}: ${card.title}'),
      ),
    );
  }

  Widget _buildItem(ThemeData theme, MsgLikeDetailItem item) {
    return ListTile(
      onTap: () => nav.space(item.user!.mid),
      leading: PendantAvatar(
        item.user!.avatar,
        size: 45,
        mid: item.user!.mid,
      ),
      title: Text.rich(
        TextSpan(
          children: [
            TextSpan(
              text: "${item.user!.nickname}",
              style: theme.textTheme.titleSmall!.copyWith(
                height: 1.5,
                color: theme.colorScheme.primary,
              ),
            ),
            TextSpan(
              text: tr('pages.msg_feed_top.like_detail.view.text_c867f82d'),
              style: TextStyle(
                fontSize: 13,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        DateFormatUtils.dateFormat(item.likeTime),
        style: theme.textTheme.bodyMedium!.copyWith(
          fontSize: 13,
          color: theme.colorScheme.outline,
        ),
      ),
    );
  }
}
