import 'dart:async';
import 'dart:collection';

import 'package:fixnum/fixnum.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/lists.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo, DetailListReply;
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_mention/item.dart';
import 'package:pilinarafuture/pages/common/reply/fold/reply_fold_mixin.dart';
import 'package:pilinarafuture/pages/common/reply/reply_controller.dart';
import 'package:pilinarafuture/pages/video/reply_reply/tree.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/id_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

class VideoReplyReplyController extends ReplyController
    with BaseReplyFoldMixin {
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
  int oid;
  // rpid 请求楼中楼回复
  Int64 rpid;
  @override
  int replyType;

  bool hasRoot = false;
  final firstFloor = Signal<ReplyInfo?>(null);

  final jumpTarget = Signal<ReplyInfo?>(null);

  late final horizontalPreview = Pref.horizontalPreview;

  @override
  String get sourceId => replyType == 1 ? IdUtils.av2bv(oid) : oid.toString();

  @override
  ReplySortType get prefSortType => Pref.reply2SortType;

  late final removedReply = HashMap<Int64, ReplyInfo>();

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  List<ReplyInfo> getDataList(response) {
    return dialog != null ? response.replies : response.root.replies;
  }

  @override
  bool customHandleResponse(bool isRefresh, Success response) {
    final data = response.response;

    if (isRefresh) {
      handleSubjectControl(data.subjectControl);
    }

    deduplicateReplies(getDataList(data), isRefresh: isRefresh);

    // reply2Reply // isDialogue.not
    if (data is DetailListReply) {
      count.value = data.root.count.toInt();
      if (isRefresh && !hasRoot) {
        firstFloor.value ??= data.root;
      }
      if (id != null) {
        focusReply(id!, data.root.replies);
        id = null;
      }

      getFoldCard(data.mixedCards);
    }

    handlePagination(
      cursor: data.cursor,
      offset: data.paginationReply.nextOffset,
    );

    return false;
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
  Future<LoadingState> customGetData() => dialog != null
      ? replyLists.dialogList(
          token: pageRead.token,
          type: replyType,
          oid: oid,
          root: rpid,
          dialog: dialog!,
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
  Future<void> onReload() {
    if (loadingState.value.isSuccess) {
      jumpTarget.value = null;
    }
    return super.onReload();
  }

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
      final current = index == -1
          ? -1
          : rows.indexWhere((row) => row.id == replyItem.id);
      if (index != -1 && current < 0) return;
      rows.insert(current + 1, replyInfo);
      loadingState.notifyMutation();
    }
  }

  Timer? _replyTimer;
  Future<void>? _inflightReply;
  final progress = Signal<double>(0);

  bool get inFetchReply => _replyTimer != null || _inflightReply != null;

  void _cancelReplyTimer() {
    _replyTimer?.cancel();
    _replyTimer = null;
  }

  void nextReplyRound() {
    _replyTimer = null;
    _inflightReply = _fetchNextReply();
  }

  void _createReplyTimer() {
    _replyTimer = Timer(const Duration(milliseconds: 300), nextReplyRound);
  }

  Future<void> _fetchNextReply() async {
    try {
      if (isEnd && foldCard != null) {
        await loadFoldList(toast: false);
      } else {
        await queryData(false);
      }
    } finally {
      _inflightReply = null;
    }
    if (!disposed) {
      if (isEnd && foldCard == null) {
        buildTree();
      } else {
        _createReplyTimer();
      }
    }
  }

  @override
  Future<void> queryData([bool isRefresh = true]) async {
    await super.queryData(isRefresh);
    if (isEnd) {
      progress.value = 1;
    } else if (count.peek() > 0) {
      progress.value =
          (loadingState.peek().dataOrNull?.length ?? 0) / count.peek();
    }
  }

  @override
  Future<void> onLoadMore() {
    if (_replyTimer != null) {
      assert(_inflightReply == null);
      _cancelReplyTimer();
      return _inflightReply = _fetchNextReply();
    } else if (_inflightReply case final future?) {
      return future;
    }
    return super.onLoadMore();
  }

  @override
  void queryBySort() {
    if (replyTree.peek() != null) return;
    super.queryBySort();
  }

  @override
  Future<void> onRefresh() async {
    if (replyTree.peek() != null) return Future.syncValue(null);
    if (_inflightReply != null) await _inflightReply;
    _cancelReplyTimer();
    return super.onRefresh();
  }

  @override
  void release() {
    _cancelReplyTimer();
    super.release();
  }

  bool showReplyTree = false;
  final replyTree = Signal<ReplyTree?>(null);

  void buildTree() {
    final data = loadingState.peek().data!;
    if (data.isEmpty) return;
    final seen = HashSet<Int64>();
    data.retainWhere((i) => seen.add(i.id));
    showReplyTree = true;
    replyTree.value = ReplyTree.build(
      data: data,
      seen: seen,
      rootId: firstFloor.peek()?.id ?? data.first.root,
      removed: removedReply,
      foldDepth: Pref.foldDepth,
    );
  }

  void toggleCollapseTree(int index) {
    replyTree
      ..peek()!.toggleCollapse(index)
      ..notifyMutation();
  }

  Future<void> onReplyByTreeNode(
    BuildContext context,
    int index,
    ReplyInfo replyItem,
  ) async {
    final tree = replyTree.peek();
    if (tree == null || index < 0 || index >= tree.length) return;
    final node = tree[index];
    if (!identical(node.reply, replyItem)) return;
    if (await composeReply(context, replyItem, replyType: replyType)
        case final replyInfo?) {
      if (disposed || !identical(tree, replyTree.peek())) return;
      final data = loadingState.peek().dataOrNull;
      final sourceIndex = data?.reverseIdentityIndexOf(replyItem) ?? -1;
      final current = tree.reverseIdentityIndexOf(node);
      if (sourceIndex < 0 || current < 0) return;
      tree.appendLeaf(replyInfo, current);
      data!.insert(sourceIndex + 1, replyInfo);
      replyTree.notifyMutation();
    }
  }

  @override
  void onRootRemoved(ReplyInfo item) {
    if (replyTree.peek()?.removeReply(item) ?? false) {
      replyTree.notifyMutation();
    }
  }
}
