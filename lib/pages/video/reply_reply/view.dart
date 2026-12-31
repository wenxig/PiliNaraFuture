import 'package:extended_nested_scroll_view/extended_nested_scroll_view.dart';
import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:get/get.dart';
import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;
import 'package:super_sliver_list/super_sliver_list.dart';

import 'package:pilinarafuture/common/skeleton/video_reply.dart';
import 'package:pilinarafuture/common/sliver_single_child_delegate.dart';
import 'package:pilinarafuture/common/widgets/filtered_replies.dart';
import 'package:pilinarafuture/common/widgets/flutter/refresh_indicator.dart';
import 'package:pilinarafuture/common/widgets/list_morph.dart';
import 'package:pilinarafuture/common/widgets/loading_widget/http_error.dart';
import 'package:pilinarafuture/common/widgets/scaffold/mini_scaffold.dart';
import 'package:pilinarafuture/common/widgets/scaffold/simple_scaffold.dart';
import 'package:pilinarafuture/common/widgets/simple_colored_box.dart';
import 'package:pilinarafuture/common/widgets/sliver/sliver_pinned_header.dart';
import 'package:pilinarafuture/common/widgets/view_safe_area.dart';
import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/rows.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/features/replies/presentation/reveal.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/common/reply/reply_footer_mixin.dart';
import 'package:pilinarafuture/pages/common/slide/common_slide_page.dart';
import 'package:pilinarafuture/pages/video/reply/widgets/reply_item_grpc.dart';
import 'package:pilinarafuture/pages/video/reply/widgets/reply_sort_button.dart';
import 'package:pilinarafuture/pages/video/reply_reply/controller.dart';
import 'package:pilinarafuture/pages/video/reply_reply/tree.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/widget_ext.dart';
import 'package:pilinarafuture/utils/num_utils.dart';
import 'package:pilinarafuture/utils/utils.dart';

class VideoReplyReplyPanel extends CommonSlidePage {
  const VideoReplyReplyPanel({
    super.key,
    super.enableSlide,
    this.id,
    required this.oid,
    required this.rpid,
    this.dialog,
    this.firstFloor,
    required this.isVideoDetail,
    required this.replyType,
    this.isNested = false,
    this.playback,
    this.share,
    this.upMid,
  });
  final Int64? id;
  final int oid;
  final Int64 rpid;
  final int? dialog;
  final ReplyInfo? firstFloor;
  final bool isVideoDetail;
  final int replyType;
  final bool isNested;
  final ReplyPlayback? playback;
  final ValueGetter<ReplyShare>? share;
  final Int64? upMid;

  static Future<void>? toReply({
    required int oid,
    required Int64 rootId,
    Int64? rpId,
    required int type,
    Uri? uri,
  }) {
    return Get.to(
      () => SimpleScaffold(
        appBar: AppBar(
          title: Text(tr('pages.video.reply_reply.view.text_f7b44156')),
          actions: [
            IconButton(
              tooltip: tr('pages.video.reply_reply.view.tooltip_fa96079c'),
              onPressed: uri == null
                  ? null
                  : () => nav.links.routeUri(uri, businessId: type),
              icon: const Icon(Icons.open_in_browser),
            ),
          ],
        ),
        body: ViewSafeArea(
          child: VideoReplyReplyPanel(
            enableSlide: false,
            oid: oid,
            share: () => ReplyShare(enterUri: uri?.toString()),
            rpid: rootId,
            isVideoDetail: false,
            replyType: type,
            firstFloor: null,
            id: rpId,
          ),
        ).constraintWidth(),
      ),
    );
  }

  @override
  State<VideoReplyReplyPanel> createState() => _VideoReplyReplyPanelState();
}

class _VideoReplyReplyPanelState extends State<VideoReplyReplyPanel>
    with TickerProviderStateMixin, CommonSlideMixin, ReplyFooterMixin {
  @override
  late final VideoReplyReplyController controller;
  late final _tag = Utils.makeHeroTag('${widget.rpid}${widget.dialog}');
  @override
  ColorScheme get colorScheme => theme.colorScheme;
  late final bool isDialogue = widget.dialog != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final primary = PrimaryScrollController.maybeOf(context);
    _scroll = primary is ExtendedNestedScrollController
        ? primary
        : controller.scrollController;
  }

  @override
  void initState() {
    super.initState();
    controller = Get.put(
      VideoReplyReplyController(
        hasRoot: widget.firstFloor != null,
        playback: widget.playback,
        id: widget.id,
        oid: widget.oid,
        rpid: widget.rpid,
        dialog: widget.dialog,
        replyType: widget.replyType,
      ),
      tag: _tag,
    );
  }

  @override
  void dispose() {
    _list.dispose();
    _branchMotion.dispose();
    Get.delete<VideoReplyReplyController>(tag: _tag);
    super.dispose();
  }

  @override
  Widget buildPage() {
    Widget child() => Stack(
      fit: StackFit.expand,
      children: [
        buildList(),
        PositionedDirectional(
          end: 16,
          bottom: 12 + MediaQuery.paddingOf(context).bottom,
          child: FilteredRepliesButton(
            oid: '${widget.oid}',
            replyType: widget.replyType,
            rootId: '${widget.rpid}',
          ),
        ),
      ],
    );
    return SimpleColoredBox(
      color: theme.canvasColor,
      child: MiniScaffold(
        body: widget.isVideoDetail
            ? Column(
                children: [
                  Container(
                    height: 45,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          width: 1,
                          color: theme.dividerColor.withValues(alpha: 0.1),
                        ),
                      ),
                    ),
                    padding: const EdgeInsets.only(left: 12, right: 2),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: <Widget>[
                        Text(
                          isDialogue
                              ? tr('pages.video.reply_reply.view.text_3cbd2c1e')
                              : tr(
                                  'pages.video.reply_reply.view.text_f7b44156',
                                ),
                        ),
                        IconButton(
                          tooltip: tr(
                            'pages.video.reply_reply.view.tooltip_3fd47edc',
                          ),
                          icon: const Icon(Icons.close, size: 20),
                          onPressed: () => finishRoute(context),
                        ),
                      ],
                    ),
                  ),
                  Expanded(child: child()),
                ],
              )
            : child(),
      ),
    );
  }

  ReplyInfo? get firstFloor => widget.firstFloor ?? controller.firstFloor.value;

  final _list = ListController();
  late ScrollController _scroll;
  final _reveal = ReplyReveal();

  void _locate(BuildContext context, ReplyInfo item, int index) {
    if (index < 0) return;
    _reveal.request(
      position: Scrollable.of(context).position,
      target: item,
      indexed: (list: _list, scroll: _scroll, index: index),
      active: () => mounted && identical(controller.jumpTarget.peek(), item),
      onEnd: () => controller.jumpTarget.value = null,
    );
  }

  @override
  Widget buildList() {
    return refreshIndicator(
      onRefresh: controller.onRefresh,
      isClampingScrollPhysics: widget.isNested,
      child: CustomScrollView(
        key: ObjectKey(_scroll),
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (!isDialogue) ...[
            if ((widget.firstFloor ?? controller.firstFloor.value)
                case final firstFloor?)
              _header(firstFloor)
            else
              SignalBuilder(
                builder: (_) {
                  final firstFloor = controller.firstFloor.value;
                  if (firstFloor == null) {
                    return const SliverToBoxAdapter();
                  }
                  return _header(firstFloor);
                },
              ),
            _sortWidget(theme.colorScheme),
          ],
          SignalBuilder(
            builder: (context) =>
                _buildBody(context, controller.loadingState.value),
          ),
        ],
      ),
    );
  }

  Widget _header(ReplyInfo firstFloor) {
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: ReplyItemGrpc(
            replyItem: firstFloor,
            replyLevel: 2,
            needDivider: false,
            onReply: (replyItem) =>
                controller.onReply(context, replyItem, index: -1),
            upMid: widget.upMid ?? controller.upMid,
            playback: widget.playback,
            share: widget.share,
            onCheckReply: (item) =>
                controller.onCheckReply(item, isManual: true),
          ),
        ),
        SliverToBoxAdapter(
          child: Divider(
            height: 20,
            color: theme.dividerColor.withValues(alpha: 0.1),
            thickness: 6,
          ),
        ),
      ],
    );
  }

  Widget _sortWidget(ColorScheme colorScheme) {
    return SliverPinnedHeader(
      backgroundColor: colorScheme.surface,
      child: Padding(
        padding: const .fromLTRB(12, 2.5, 6, 2.5),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final limit = BoxConstraints(maxWidth: constraints.maxWidth * .38);
            return Row(
              spacing: 6,
              children: [
                ConstrainedBox(
                  constraints: limit,
                  child: SignalBuilder(
                    builder: (_) {
                      final count = controller.count.value;
                      return count != -1
                          ? Text(
                              tr('pages.video.reply_reply.view.text_eb421855', [
                                NumUtils.numFormat(count),
                              ]),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: .w600,
                              ),
                            )
                          : const SizedBox.shrink();
                    },
                  ),
                ),
                IconButton(
                  visualDensity: .compact,
                  onPressed: () {
                    controller.jumpTarget.value = null;
                    if (controller.replyTree.peek() != null) {
                      controller
                        ..showReplyTree = !controller.showReplyTree
                        ..replyTree.notifyMutation();
                      return;
                    }

                    if (controller.isEnd && controller.foldCard == null) {
                      controller.buildTree();
                    } else if (controller.inFetchReply) {
                      SmartDialog.showToast(
                        tr('pages.video.reply_reply.view.showtoast_75dcccba'),
                      );
                    } else {
                      if (controller.foldCard != null) {
                        controller.nextReplyRound();
                        return;
                      }
                      final count = controller.count.peek();
                      if (count != -1) {
                        final total = (count / 20).ceil();
                        final remain = total - (controller.page - 1);
                        if (remain < 5) {
                          controller.nextReplyRound();
                          return;
                        }
                      }
                      showConfirmDialog(
                        context: context,
                        title: Text(
                          tr('pages.video.reply_reply.view.text_512bad90'),
                        ),
                        content: Text(
                          tr('pages.video.reply_reply.view.text_5b34e868'),
                        ),
                        onConfirm: controller.nextReplyRound,
                      );
                    }
                  },
                  icon: const Icon(Icons.view_comfortable_outlined, size: 22),
                  color: colorScheme.outline,
                  tooltip: tr('pages.video.reply_reply.view.tooltip_9ee93365'),
                ),
                Expanded(
                  child: SignalBuilder(
                    builder: (_) => LinearProgressIndicator(
                      // ignore: deprecated_member_use
                      year2023: true,
                      borderRadius: const .all(.circular(4)),
                      value: controller.progress.value,
                      stopIndicatorColor: Colors.transparent,
                    ),
                  ),
                ),
                ConstrainedBox(
                  constraints: limit,
                  child: SignalBuilder(
                    builder: (_) => ReplySortButton(
                      label: controller.sortType.value.label,
                      onPressed: controller.queryBySort,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // The model changes immediately. Only the outgoing rows stay in the lazy
  // builder until the spring settles, with their actions and focus excluded.
  late final _branchMotion = AnimationController(vsync: this);
  ReplyTreeNode? _branch;
  int _branchIndex = -1;
  int _branchLength = 0;
  List<ReplyTreeNode> _outgoing = const [];

  void _toggleBranch(ReplyTree tree, int index) {
    final parent = tree[index];
    final open = parent.collapsed != 0;
    final reduced = MediaQuery.disableAnimationsOf(context);
    if (!identical(_branch, parent) || reduced) {
      _branchMotion.value = open ? 0 : 1;
    }
    _branch = reduced ? null : parent;
    _branchIndex = index;
    _outgoing = open || reduced
        ? const []
        : tree
              .skip(index + 1)
              .takeWhile((row) => row.depth > parent.depth)
              .toList();
    final before = tree.length;
    controller.toggleCollapseTree(index);
    _branchLength = (tree.length - before).abs();
    if (reduced) return;
    final spring = disclosureSpring(
      _branchMotion.value,
      _branchMotion.velocity,
      open,
    );
    (open
            ? _branchMotion.animateWith(spring)
            : _branchMotion.animateBackWith(spring))
        .then((_) {
          if (!mounted) return;
          _outgoing = const [];
          _branch = null;
          controller.replyTree.notifyMutation();
        });
  }

  Widget _buildBody(
    BuildContext context,
    LoadingState<List<ReplyInfo>?> loadingState,
  ) {
    final target = controller.jumpTarget.value;
    switch (loadingState) {
      case Loading():
        return const SliverPrototypeExtentList(
          prototypeItem: VideoReplySkeleton(),
          delegate: SliverSingleChildDelegate(
            count: 8,
            child: VideoReplySkeleton(),
          ),
        );
      case Success(:final response!):
        if (controller.replyTree.value case final tree?
            when controller.showReplyTree) {
          final active =
              _branchIndex >= 0 &&
              _branchIndex < tree.length &&
              identical(tree[_branchIndex], _branch);
          final outgoing = active ? _outgoing : const <ReplyTreeNode>[];
          final first = _branchIndex + 1;
          final last = active ? first + _branchLength : first;
          if (target != null) {
            for (final (index, node) in tree.indexed) {
              if (identical(node.reply, target)) {
                _locate(
                  context,
                  target,
                  index >= first ? index + outgoing.length : index,
                );
                break;
              }
            }
          }
          return SuperSliverList.builder(
            listController: _list,
            itemCount: tree.length + outgoing.length + 1,
            itemBuilder: (context, slot) {
              final inBranch = slot >= first && slot < last;
              final leaving = inBranch && outgoing.isNotEmpty;
              final index = slot >= last ? slot - outgoing.length : slot;
              if (!leaving && index == tree.length) {
                return buildEndItem();
              }

              final node = leaving ? outgoing[slot - first] : tree[index];
              final child = ReplyItemGrpc(
                replyItem: node.reply,
                replyLevel: 2,
                upMid: controller.upMid,
                playback: widget.playback,
                share: widget.share,
                onCheckReply: (item) =>
                    controller.onCheckReply(item, isManual: true),
                needDivider: false,
                depth: node.depth,
                reason: node.reason,
                onReply: (reply) =>
                    controller.onReplyByTreeNode(context, index, reply),
                onDelete: controller.onRemove,
                collapsed: node.collapsed,
                toggleCollapse: node.isLeaf
                    ? null
                    : () => _toggleBranch(tree, index),
                onScrollLeft: node.depth > 0
                    ? () {
                        if (node.parent case final parent?) {
                          controller.jumpTarget.set(parent.reply, force: true);
                        }
                      }
                    : null,
              );
              if (inBranch) {
                return AnimatedBuilder(
                  animation: _branchMotion,
                  child: leaving ? child : _reveal.row(node.reply, child),
                  builder: (_, value) => MorphBody(
                    progress: _branchMotion.value,
                    open: !leaving,
                    origin: Alignment.topLeft,
                    child: value!,
                  ),
                );
              }
              return _reveal.row(node.reply, child);
            },
          );
        } else {
          if (target != null) {
            _locate(
              context,
              target,
              response.indexWhere((item) => identical(item, target)),
            );
          }
          return SuperSliverList.builder(
            listController: _list,
            itemBuilder: (context, index) {
              if (index == response.length) {
                return buildFooter();
              }

              final child = _replyItem(context, response[index], index);
              return _reveal.row(response[index], child);
            },
            itemCount: response.length + 1,
          );
        }
      case Failure(:final errMsg):
        return HttpError(errMsg: errMsg, onReload: controller.onReload);
    }
  }

  Widget _replyItem(BuildContext context, ReplyInfo replyItem, int index) {
    return ReplyItemGrpc(
      replyItem: replyItem,
      replyLevel: isDialogue ? 3 : 2,
      onReply: (replyItem) =>
          controller.onReply(context, replyItem, index: index),
      onDelete: controller.onRemove,
      upMid: controller.upMid,
      dialogueCallback: isDialogue
          ? _onJumpToParent
          : (replyItem) => _showDialogue(context, replyItem),
      getReplyChain: () => replyChain(
        controller.loadingState.peek().dataOrNull ?? const [],
        replyItem,
        firstFloor,
      ),
      playback: widget.playback,
      share: widget.share,
      onCheckReply: (item) => controller.onCheckReply(item, isManual: true),
    );
  }

  void _onJumpToParent(ReplyInfo replyItem) {
    if (!controller.focusReply(replyItem.parent)) {
      SmartDialog.showToast(
        tr('pages.video.reply_reply.view.showtoast_220b7c71'),
      );
    }
  }

  void _showDialogue(BuildContext context, ReplyInfo replyItem) {
    MiniScaffold.of(context).showBottomSheet(
      constraints: const BoxConstraints(),
      (context) => VideoReplyReplyPanel(
        oid: replyItem.oid.toInt(),
        rpid: replyItem.root,
        dialog: replyItem.dialog.toInt(),
        replyType: widget.replyType,
        isVideoDetail: true,
        isNested: widget.isNested,
        playback: widget.playback,
        share: widget.share,
      ),
    );
  }
}
