import 'package:dio/dio.dart';
import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart';
import 'package:pilinarafuture/grpc/bilibili/pagination.pb.dart';
import 'package:pilinarafuture/grpc/reply.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';

final replyLists = ReplyLists(
  revision: () => activeAccounts.revision,
  filter: () => ReplyFilter.instance,
);

/// Both thread endpoints expose a list plus a cursor. Only detail pages own
/// the root and folded cards. Keep that distinction out of the list widget.
final class ThreadPage {
  const ThreadPage({
    required this.rows,
    required this.subject,
    required this.cursor,
    required this.offset,
    this.root,
    this.cards = const [],
  });

  factory ThreadPage.detail(DetailListReply value) => ThreadPage(
    rows: value.root.replies,
    subject: value.subjectControl,
    cursor: value.cursor,
    offset: value.paginationReply.nextOffset,
    root: value.root,
    cards: value.mixedCards,
  );

  factory ThreadPage.dialog(DialogListReply value) => ThreadPage(
    rows: value.replies,
    subject: value.subjectControl,
    cursor: value.cursor,
    offset: value.paginationReply.nextOffset,
  );

  final List<ReplyInfo> rows;
  final SubjectControl subject;
  final CursorReply cursor;
  final String offset;
  final ReplyInfo? root;
  final List<MixedCard> cards;
}

/// Requests own their response messages. Apply local rules only after checking
/// the session and cancellation token. Model inference belongs to visible rows.
final class ReplyLists {
  const ReplyLists({
    required this.revision,
    required this.filter,
    this.source = const ReplyGrpc(),
  });
  final ReplyGrpc source;
  final int Function() revision;
  final ReplyFilter Function() filter;
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);

  /// Use the first eligible comment from one page. Reading another page
  /// for an optional preview can amplify requests while scrolling.
  Future<LoadingState<VideoReplyPreview?>> preview(
    int aid,
    CancelToken token,
  ) async {
    final result = await mainList(
      type: 1,
      oid: aid,
      mode: Mode.MAIN_LIST_HOT,
      skipEmptyPages: false,
      offset: null,
      token: token,
    );
    return result.mapSuccess((data) {
      for (final reply in data.replies) {
        final text = reply.content.message.trim();
        if (text.isNotEmpty && reply.id.toInt() > 0) {
          return VideoReplyPreview(
            id: reply.id,
            author: reply.member.name,
            text: text,
          );
        }
      }
      return null;
    });
  }

  Future<LoadingState<MainListReply>> mainList({
    required int type,
    required int oid,
    Int64? rpid,
    required Mode mode,
    required String? offset,
    String? Function()? intro,
    bool skipEmptyPages = true,
    CancelToken? token,
  }) async {
    final session = revision();
    bool current() => token?.isCancelled != true && revision() == session;
    final seen = <String?>{};
    while (current()) {
      seen.add(offset);
      final result = await source.mainList(
        MainListReq(
          oid: Int64(oid),
          type: Int64(type),
          rpid: rpid,
          mode: mode,
          pagination: offset == null ? null : FeedPagination(offset: offset),
        ),
        token,
      );
      if (!current()) return _cancelled;
      if (result is! Success<MainListReply>) return result;
      final data = result.response;
      _applyRules(filter(), data, intro?.call());
      if (!skipEmptyPages ||
          data.hasUpTop() ||
          data.replies.isNotEmpty ||
          data.cursor.isEnd) {
        return result;
      }
      final next = data.paginationReply.nextOffset;
      if (next.isEmpty || seen.contains(next)) {
        // Otherwise the next scroll would restart the same all-hidden cycle.
        data.ensureCursor().isEnd = true;
        return result;
      }
      offset = next;
    }
    return _cancelled;
  }

  static void _applyRules(
    ReplyFilter engine,
    MainListReply data,
    String? intro,
  ) {
    final upMid = data.subjectControl.upMid.toInt();
    ReplySample sample(ReplyInfo r) => ReplySample.grpc(r, upMid: upMid);
    if (data.hasUpTop()) {
      final top = data.upTop;
      top.ensureReplyControl().isUpTop = true;
      final pinned = [top];
      engine.prune(pinned, sample, intro: intro);
      if (pinned.isEmpty) {
        data.clearUpTop();
      } else {
        engine.prune(top.replies, sample);
      }
    }
    engine.prune(data.replies, sample, intro: intro);
    for (final row in data.replies) {
      if (row.replies.isNotEmpty) engine.prune(row.replies, sample);
    }
  }

  Future<LoadingState<T>> _children<T>({
    required CancelToken? token,
    required Future<LoadingState<T>> Function() read,
    required List<ReplyInfo> Function(T) rows,
    required int? Function(T) author,
    Map<Int64, ReplyInfo>? removed,
  }) async {
    if (token?.isCancelled == true) return _cancelled;
    final session = revision();
    final result = await read();
    if (token?.isCancelled == true || session != revision()) return _cancelled;
    if (result case Success(:final response)) {
      final owner = author(response);
      filter().prune(
        rows(response),
        (r) => ReplySample.grpc(r, upMid: owner),
        onRemoved: (r) => removed?[r.id] = r,
      );
    }
    return result;
  }

  Future<LoadingState<ThreadPage>> detailList({
    required int type,
    required int oid,
    required Int64 root,
    required Int64 rpid,
    required Mode mode,
    required String? offset,
    Map<Int64, ReplyInfo>? removed,
    CancelToken? token,
  }) async => (await _children(
    token: token,
    read: () => source.detailList(
      DetailListReq(
        oid: Int64(oid),
        type: Int64(type),
        root: root,
        rpid: rpid,
        scene: DetailListScene.REPLY,
        mode: mode,
        pagination: offset == null ? null : FeedPagination(offset: offset),
      ),
      token,
    ),
    rows: (data) => data.root.replies,
    author: (data) => data.subjectControl.upMid.toInt(),
    removed: removed,
  )).mapSuccess(ThreadPage.detail);

  Future<LoadingState<FoldListResp>> foldList({
    required int type,
    required int oid,
    required FeedPagination pagination,
    int? upMid,
    Map<Int64, ReplyInfo>? removed,
    CancelToken? token,
  }) => _children(
    token: token,
    read: () => source.foldList(
      FoldListReq(
        oid: Int64(oid),
        type: Int64(type),
        pagination: pagination,
      ),
      token,
    ),
    rows: (data) => data.replies,
    author: (_) => upMid,
    removed: removed,
  );

  Future<LoadingState<ThreadPage>> dialogList({
    required int type,
    required int oid,
    required Int64 root,
    required int dialog,
    required String? offset,
    Map<Int64, ReplyInfo>? removed,
    CancelToken? token,
  }) async => (await _children(
    token: token,
    read: () => source.dialogList(
      DialogListReq(
        oid: Int64(oid),
        type: Int64(type),
        root: root,
        dialog: Int64(dialog),
        pagination: offset == null ? null : FeedPagination(offset: offset),
      ),
      token,
    ),
    rows: (data) => data.replies,
    author: (data) => data.subjectControl.upMid.toInt(),
    removed: removed,
  )).mapSuccess(ThreadPage.dialog);
}
