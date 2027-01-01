import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/video_reply.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/dialog/simple_dialog_option.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/pendant_avatar.dart';
import 'package:pilinarafuture/common/widgets/selection_text.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_floating_header.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/design/theme/context.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/reviews/data/source.dart';
import 'package:pilinarafuture/features/reviews/presentation/stars.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/pgc_review_type.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_review/author.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_review/list.dart';
import 'package:pilinarafuture/pages/pgc_review/child/controller.dart';
import 'package:pilinarafuture/pages/pgc_review/post/view.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/runtime/tab_children.dart';
import 'package:pilinarafuture/runtime/view_model.dart';
import 'package:pilinarafuture/utils/bili_utils.dart';
import 'package:pilinarafuture/utils/num_utils.dart';

class PgcReviewChildPage extends StatefulWidget {
  final TabChildren<PgcReviewType, PgcReviewController> links;
  const PgcReviewChildPage({
    super.key,
    required this.links,
    required this.type,
    required this.name,
    required this.mediaId,
  });

  final PgcReviewType type;
  final String name;
  final int mediaId;

  @override
  State<PgcReviewChildPage> createState() => _PgcReviewChildPageState();
}

class _PgcReviewChildPageState extends State<PgcReviewChildPage>
    with AutomaticKeepAliveClientMixin, ModelOwner {
  late final PgcReviewController _controller;
  late final isLongReview = widget.type == PgcReviewType.long;

  @override
  void initState() {
    super.initState();
    _controller = own(
      PgcReviewController(type: widget.type, mediaId: widget.mediaId),
    );
    onDispose(widget.links.attach(widget.type, _controller));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    return refreshIndicator(
      onRefresh: _controller.onRefresh,
      child: CustomScrollView(
        controller: _controller.scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          _buildHeader(theme),
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.viewPaddingOf(context).bottom + 100,
            ),
            sliver: LoadView.sliver(
              source: _controller.loadingState,
              builder: (_, state) => _buildBody(theme, state),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    ThemeData theme,
    LoadingState<List<PgcReviewItemModel>?> loadingState,
  ) {
    switch (loadingState) {
      case Loading():
        return const SliverPrototypeExtentList(
          prototypeItem: VideoReplySkeleton(),
          delegate: SliverSingleChildDelegate(
            count: 8,
            child: VideoReplySkeleton(),
          ),
        );
      case Success(:final response):
        if (response != null && response.isNotEmpty) {
          final divider = Divider(
            height: 1,
            color: theme.colorScheme.outline.withValues(alpha: 0.1),
          );
          return SliverList.separated(
            itemBuilder: (context, index) {
              if (index == response.length - 1) {
                _controller.onLoadMore();
              }
              return _itemWidget(theme, response[index]);
            },
            itemCount: response.length,
            separatorBuilder: (context, index) => divider,
          );
        }
        return HttpError(onReload: _controller.onReload);
      case Failure(:final errMsg):
        return HttpError(errMsg: errMsg, onReload: _controller.onReload);
    }
  }

  Widget _itemWidget(ThemeData theme, PgcReviewItemModel item) {
    final author = item.author ?? Author();
    Future<void> change(ReviewAction action) async {
      final result = await _controller.change(item, action);
      if (!mounted || result == null) return;
      if (!result.isSuccess) {
        result.toast();
      } else if (action == ReviewAction.delete) {
        SmartDialog.showToast(
          tr('pages.pgc_review.child.controller.showtoast_5223f91b'),
        );
      }
    }

    void showMore() => showAppDialog(
      context: context,
      builder: (dialog) => SimpleDialog(
        clipBehavior: Clip.hardEdge,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        children: [
          if (item.reviewId != null &&
              author.mid == activeAccounts.main.mid) ...[
            DialogOption(
              child: Text(
                tr('pages.pgc_review.child.view.text_05183656'),
                style: const TextStyle(fontSize: 14),
              ),
              onPressed: () async {
                if (!finishRoute(dialog)) return;
                final saved = await editReview(
                  context,
                  name: widget.name,
                  mediaId: widget.mediaId,
                  reviewId: item.reviewId,
                  content: item.content,
                  stars: item.score,
                  source: _controller.source,
                );
                if (mounted && saved) _controller.onRefresh();
              },
            ),
            DialogOption(
              child: Text(
                tr('pages.pgc_review.child.view.text_2f9daa82'),
                style: const TextStyle(fontSize: 14),
              ),
              onPressed: () {
                if (!finishRoute(dialog)) return;
                showConfirmDialog(
                  context: context,
                  title: Text(tr('pages.pgc_review.child.view.text_aa1be1f4')),
                  onConfirm: () => change(.delete),
                );
              },
            ),
          ],
          DialogOption(
            child: Text(
              tr('pages.pgc_review.child.view.text_d2433b5a'),
              style: const TextStyle(fontSize: 14),
            ),
            onPressed: () {
              if (!finishRoute(dialog)) return;
              nav.open(
                RouteId.webview,
                parameters: {
                  'url':
                      'https://www.bilibili.com/appeal/?reviewId=${item.reviewId}&type=shortComment&mediaId=${widget.mediaId}',
                },
              );
            },
          ),
        ],
      ),
    );

    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        onTap: isLongReview && item.articleId != null
            ? () => nav.open(
                RouteId.articlePage,
                parameters: {'id': item.articleId!.toString(), 'type': 'read'},
              )
            : null,
        onLongPress: !isLongReview ? showMore : null,
        onSecondaryTap: !isLongReview && !PlatformUtils.isMobile
            ? showMore
            : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PressTarget(
                behavior: HitTestBehavior.opaque,
                onTap: author.mid == null ? null : () => nav.space(author.mid),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    PendantAvatar(
                      author.avatar,
                      size: 34,
                      mid: author.mid,
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        spacing: 2,
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            spacing: 6,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Flexible(
                                child: Text(
                                  author.uname ?? '',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color:
                                        author.vip != null &&
                                            author.vip!.status > 0 &&
                                            author.vip!.type == 2
                                        ? theme.colorScheme.vipColor
                                        : theme.colorScheme.outline,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              if (author.level case final level?)
                                BiliUtils.levelPicture(level, height: 11),
                            ],
                          ),
                          Row(
                            children: [
                              if (item.pushTimeStr != null) ...[
                                Flexible(
                                  child: Text(
                                    item.pushTimeStr!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: theme.colorScheme.outline,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                              ],
                              ReviewStars(stars: item.score),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              if (item.title case final title?)
                Text(
                  title,
                  style: const TextStyle(
                    height: 1.75,
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              if (isLongReview)
                Text(item.content ?? '', style: const TextStyle(height: 1.75))
              else
                SelectionText(
                  item.content ?? '',
                  style: const TextStyle(height: 1.75),
                ),
              Builder(
                builder: (context) {
                  final Color color = theme.colorScheme.outline;
                  final Color primary = theme.colorScheme.primary;
                  final ButtonStyle style = TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    visualDensity: VisualDensity.compact,
                  );
                  final isLike = item.stat?.liked == 1;
                  late final isDislike = item.stat?.disliked == 1;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (!isLongReview)
                        SizedBox(
                          height: 32,
                          child: TextButton(
                            style: const ButtonStyle(
                              visualDensity: .compact,
                              tapTargetSize: .shrinkWrap,
                              padding: WidgetStatePropertyAll(.zero),
                              minimumSize: WidgetStatePropertyAll(.square(40)),
                            ),
                            onPressed: item.reviewId == null
                                ? null
                                : () => change(.dislike),
                            child: Icon(
                              isDislike
                                  ? FontAwesomeIcons.solidThumbsDown
                                  : FontAwesomeIcons.thumbsDown,
                              size: 16,
                              color: isDislike ? primary : color,
                            ),
                          ),
                        ),
                      SizedBox(
                        height: 32,
                        child: TextButton(
                          style: style,
                          onPressed: isLongReview || item.reviewId == null
                              ? null
                              : () => change(.like),
                          child: Row(
                            spacing: 4,
                            children: [
                              Icon(
                                isLike
                                    ? FontAwesomeIcons.solidThumbsUp
                                    : FontAwesomeIcons.thumbsUp,
                                size: 16,
                                color: isLike ? primary : color,
                              ),
                              Text(
                                NumUtils.numFormat(item.stat?.likes ?? 0),
                                style: TextStyle(
                                  color: isLike ? primary : color,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) => SliverFloatingHeaderWidget(
    backgroundColor: theme.colorScheme.surface,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(12, 2.5, 6, 2.5),
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          SignalBuilder(
            builder: (_) {
              final count = _controller.count.value;
              return count == null
                  ? const SizedBox.shrink()
                  : Text(
                      tr('pages.pgc_review.child.view.text_43e89816', [
                        NumUtils.numFormat(count),
                      ]),
                      style: const TextStyle(fontSize: 13),
                    );
            },
          ),
          TextButton.icon(
            style: Style.buttonStyle,
            onPressed: _controller.queryBySort,
            icon: Icon(
              Icons.sort,
              size: 16,
              color: theme.colorScheme.secondary,
            ),
            label: SignalBuilder(
              builder: (_) => Text(
                _controller.sortType.value.label,
                style: TextStyle(
                  fontSize: 13,
                  color: theme.colorScheme.secondary,
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  @override
  bool get wantKeepAlive => true;
}
