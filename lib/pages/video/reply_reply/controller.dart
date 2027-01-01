import 'dart:collection';

import 'package:fixnum/fixnum.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/replies/application/lists.dart';
import 'package:pilinarafuture/features/replies/application/rows.dart';
import 'package:pilinarafuture/features/replies/application/traversal.dart';
import 'package:pilinarafuture/features/replies/application/tree.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/common/reply/fold/reply_fold_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/reply_controller.dart';
import 'package:pilinarafuture/settings/replies.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

class VideoReplyReplyController extends ReplyController<ThreadPage>
    with BaseReplyFoldMixin<ThreadPage> {
  VideoReplyReplyController({
    required this.hasRoot,
    this.playback,
    required this.id,
    required this.oid,
    required this.rpid,
    required this.dialog,
    required this.replyType,
  });
  @override
  final ReplyPlayback? playback;
  final int? dialog;
  Int64? id;
  // 视频aid 请求时使用的oid
  @override
  final int oid;
  // rpid 请求楼中楼回复
  final Int64 rpid;
  @override
  final int replyType;

  final bool hasRoot;
  final firstFloor = Signal<ReplyInfo?>(null);

  final jumpTarget = Signal<ReplyInfo?>(null);

  late final horizontalPreview = prefs.read(K.horizontalPreview);

  @override
  String get sourceId => replyType == 1 ? IdUtils.av2bv(oid) : oid.toString();

  @override
  ReplySortType get prefSortType => prefs.reply2SortType;

  @override
  final Map<Int64, ReplyInfo> removedReply = HashMap<Int64, ReplyInfo>();

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<ReplyInfo> getDataList(ThreadPage response) => response.rows;

  @override
  bool customHandleResponse(bool isRefresh, Success<ThreadPage> response) {
    final data = response.response;
    if (isRefresh) handleSubjectControl(data.subject);
    deduplicateReplies(data.rows, isRefresh: isRefresh);
    if (data.root case final root?) {
      count.value = root.count.toInt();
      if (isRefresh && !hasRoot) firstFloor.value = root;
      getFoldCard(data.cards);
    }
    if (id case final target?) {
      focusReply(target, data.rows);
      id = null;
    }
    handlePagination(cursor: data.cursor, offset: data.offset);
    return false;
  }

  @override
  void applyPage(bool isRefresh, Success<ThreadPage> response) {
    super.applyPage(isRefresh, response);
    final total = count.peek();
    final loaded = loadingState.peek().dataOrNull?.length ?? 0;
    progress.value = isEnd
        ? 1
        : total > 0
        ? (loaded / total).clamp(0, 1).toDouble()
        : 0;
  }

  bool focusReply(Int64 id, [List<ReplyInfo>? replies]) {
    for (final item
        in replies ?? loadingState.peek().dataOrNull ?? const <ReplyInfo>[]) {
      if (item.id == id) {
        jumpTarget.set(item, force: true);
        return true;
      }
    }
    return false;
  }

  @override
  Future<LoadingState<ThreadPage>> customGetData() => dialog != null
      ? replyLists.dialogList(
          token: pageRead.token,
          type: replyType,
          oid: oid,
          root: rpid,
          dialog: dialog!,
          removed: removedReply,
          offset: nextOffset,
        )
      : replyLists.detailList(
          token: pageRead.token,
          type: replyType,
          oid: oid,
          root: rpid,
          rpid: id ?? Int64.ZERO,
          mode: mode,
          offset: nextOffset,
          removed: removedReply,
        );

  @override
  Future<void> onReply(
    BuildContext context,
    covariant ReplyInfo replyItem, {
    int? oid,
    int? replyType,
    covariant int index = -1,
    MentionItem? mentionItem,
  }) async {
    assert(index != -1 || replyItem.root == replyItem.id);

    if (await composeReply(context, replyItem, replyType: this.replyType)
        case final replyInfo?) {
      final rows = loadingState.peek().dataOrNull;
      if (rows == null || disposed) return;
      final current = index == -1 ? -1 : replyIndex(rows, replyItem);
      if (index != -1 && current < 0) return;
      if (!acceptPosted(replyInfo)) return;
      final parent = current < 0 ? null : rows[current];
      rows.insert(current + 1, replyInfo);
      if (replyTree.peek() case final tree?) {
        tree.insert(replyInfo, parent: parent);
        replyTree.notifyMutation();
      }
      loadingState.notifyMutation();
    }
  }

  final progress = Signal<double>(0);
  late final _pages = ThreadTraversal(
    session: () =>
        disposed || replyTree.peek() != null ? null : activeAccounts.revision,
    next: _readNext,
    complete: buildTree,
  );

  bool get inFetchReply => _pages.running;

  Future<void> nextReplyRound() => _pages.start();

  Future<ThreadStep> _readNext() async {
    if (isEnd) {
      if (foldCard != null) await loadFoldList(toast: false);
      return foldCard == null ? .complete : .stopped;
    }
    final before = nextOffset;
    await queryData(false);
    if (isEnd) return foldCard == null ? .complete : .more;
    // Empty pages are valid after local filtering. The server cursor, not the
    // number of visible rows, tells us whether this request made progress.
    return before == nextOffset ? .stopped : .more;
  }

  @override
  Future<void> onLoadMore() => _pages.advance() ?? super.onLoadMore();

  @override
  Future<void> onRefresh() {
    if (disposed) return Future<void>.value();
    // A tree belongs to exactly one ordering and cursor generation. Keep it
    // while switching modes, but never project refreshed rows through it.
    showReplyTree = false;
    replyTree.value = null;
    jumpTarget.value = null;
    _pages.stop();
    removedReply.clear();
    progress.value = 0;
    return super.onRefresh();
  }

  @override
  void release() {
    _pages.stop();
    super.release();
  }

  bool showReplyTree = false;
  final replyTree = Signal<ReplyTree?>(null);

  void buildTree() {
    final data = loadingState.peek().dataOrNull;
    if (disposed || data == null || data.isEmpty) return;
    showReplyTree = true;
    replyTree.value = appPerformance.measureSync(
      .commentTree,
      () => ReplyTree.build(
        data: data,
        rootId: firstFloor.peek()?.id ?? rpid,
        removed: removedReply,
        foldDepth: prefs.read(K.foldDepth),
      ),
    );
  }

  void toggleCollapseTree(int index) {
    replyTree
      ..peek()!.toggleCollapse(index)
      ..notifyMutation();
  }

  @override
  void onRootRemoved(ReplyInfo item) {
    if (replyTree.peek()?.removeReply(item) ?? false) {
      replyTree.notifyMutation();
    }
  }
}
