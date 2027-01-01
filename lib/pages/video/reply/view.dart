import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/common/skeleton/video_reply.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/filtered_replies.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_floating_header.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/presentation/reveal.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo, MainListReply;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/fab_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/reply_footer_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/vote/reply_vote_item.dart';
import 'package:pilinarafuture/pages/video/reply/controller.dart';
import 'package:pilinarafuture/pages/video/reply/widgets/reply_item_grpc.dart';
import 'package:pilinarafuture/pages/video/reply/widgets/reply_sort_button.dart';
import 'package:pilinarafuture/presentation/load_view.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/feed_back.dart';

class VideoReplyPanel extends StatefulWidget {
  const VideoReplyPanel({
    super.key,
    this.replyLevel = 1,
    required this.controller,
    required this.isNested,
  });

  final int replyLevel;
  final VideoReplyController controller;
  final bool isNested;

  @override
  State<VideoReplyPanel> createState() => _VideoReplyPanelState();
}

class _VideoReplyPanelState extends State<VideoReplyPanel>
    with
        AutomaticKeepAliveClientMixin,
        SingleTickerProviderStateMixin,
        BaseFabMixin,
        FabMixin,
        ReplyFooterMixin<VideoReplyPanel, MainListReply> {
  @override
  late ColorScheme colorScheme;
  @override
  VideoReplyController get controller => widget.controller;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (controller.loadingState.value is Loading) {
      controller.queryData();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    colorScheme = ColorScheme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return fabAnimWrapper(
      child: refreshIndicator(
        onRefresh: controller.onRefresh,
        isClampingScrollPhysics: widget.isNested,
        child: ScaffoldLayout(
          body: CustomScrollView(
            controller: widget.isNested ? null : controller.scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            key: const PageStorageKey(_VideoReplyPanelState),
            slivers: [
              SliverFloatingHeaderWidget(
                backgroundColor: colorScheme.surface,
                child: Padding(
                  padding: const .fromLTRB(12, 2.5, 6, 2.5),
                  child: SignalBuilder(
                    builder: (_) {
                      final sortType = controller.sortType.value;
                      return Row(
                        mainAxisAlignment: .spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              sortType.desc,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: .w600,
                              ),
                            ),
                          ),
                          Flexible(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: ReplySortButton(
                                label: sortType.descShort,
                                onPressed: controller.queryBySort,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              LoadView.sliver(
                source: controller.loadingState,
                builder: _buildBody,
              ),
            ],
          ),
          fab: SlideTransition(
            position: fabAnimation,
            child: Padding(
              padding: .only(
                right: kFloatingActionButtonMargin,
                bottom: kFloatingActionButtonMargin + padding.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  FilteredRepliesButton(
                    oid: '${controller.aid}',
                    replyType: controller.replyType,
                  ),
                  FloatingActionButton(
                    heroTag: null,
                    onPressed: () {
                      feedBack();
                      controller.onReply(
                        context,
                        null,
                        oid: controller.aid,
                        replyType: controller.replyType,
                        mentionItem: controller.mentionItem,
                      );
                    },
                    tooltip: tr('pages.video.reply.view.tooltip_0bfca7bd'),
                    child: const Icon(Icons.reply),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  final _reveal = ReplyReveal();

  Widget _buildBody(
    BuildContext context,
    LoadingState<List<ReplyInfo>?> loadingState,
  ) {
    switch (loadingState) {
      case Loading():
        return const SliverPrototypeExtentList(
          prototypeItem: VideoReplySkeleton(),
          delegate: SliverSingleChildDelegate(
            count: 5,
            child: VideoReplySkeleton(),
          ),
        );
      case Success(:final response):
        if (response != null && response.isNotEmpty) {
          var count = response.length + 1;
          final voteCard = controller.voteCard;
          final hasVote = voteCard != null;
          if (hasVote) {
            count++;
          }
          final target = controller.targetRootRpId;
          final targetIndex = target == null
              ? -1
              : response.indexWhere((item) => item.id == target);
          if (targetIndex >= 0) {
            final selected = response[targetIndex];
            _reveal.request(
              position: Scrollable.of(context).position,
              target: selected,
              active: () =>
                  mounted &&
                  !controller.disposed &&
                  controller.targetRootRpId == selected.id &&
                  identical(
                    response,
                    controller.loadingState.peek().dataOrNull,
                  ),
              onEnd: () {
                controller.clearTargetRootRpId();
                controller.loadingState.notifyMutation();
              },
            );
          }
          return SliverList.builder(
            itemBuilder: (context, index) {
              if (hasVote) {
                if (index == 0) {
                  return buildVoteCard(context, colorScheme, voteCard);
                } else {
                  index--;
                }
              }
              if (index == response.length) {
                return buildFooter();
              } else {
                final item = response[index];
                final child = ReplyItemGrpc(
                  replyItem: item,
                  replyLevel: widget.replyLevel,
                  replyReply: controller.replyReply,
                  onReply: (item) => controller.onReply(context, item),
                  onDelete: controller.onRemove,
                  upMid: controller.upMid,
                  playback: controller.playback,
                  share: controller.shareReply,
                  onCheckReply: (item) =>
                      controller.onCheckReply(Navigator.of(context), item),
                  onToggleTop: controller.onToggleTop,
                );
                return _reveal.row(item, child);
              }
            },
            itemCount: count,
          );
        }

        final child = emptyWidget();
        if (controller.voteCard case final voteCard?) {
          return SliverMainAxisGroup(
            slivers: [
              SliverToBoxAdapter(
                child: buildVoteCard(context, colorScheme, voteCard),
              ),
              child,
            ],
          );
        }
        return child;
      case Failure(:final errMsg):
        return HttpError(errMsg: errMsg, onReload: controller.onReload);
    }
  }
}
