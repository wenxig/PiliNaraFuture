import 'package:pilinarafuture/services/ai_reply/filter.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart';
import 'package:pilinarafuture/grpc/bilibili/pagination.pb.dart';
import 'package:pilinarafuture/grpc/grpc_req.dart';
import 'package:pilinarafuture/grpc/url.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:fixnum/fixnum.dart';

abstract final class ReplyGrpc {
  static Future<LoadingState<MainListReply>> mainList({
    required int type,
    required int oid,
    Int64? rpid,
    required Mode mode,
    required String? offset,
    String? Function()? intro,
    bool skipEmptyPages = true,
  }) async {
    final res = await GrpcReq.request(
      GrpcUrl.mainList,
      MainListReq(
        oid: Int64(oid),
        type: Int64(type),
        rpid: rpid,
        // cursor: CursorReq(
        //   mode: mode,
        //   next: cursorNext,
        // ),
        mode: mode,
        pagination: offset == null ? null : FeedPagination(offset: offset),
      ),
      MainListReply.fromBuffer,
    );
    if (res case Success(:final response)) {
      final upMid = response.subjectControl.upMid.toInt();
      final engine = ReplyFilter.instance;
      ReplySample sample(ReplyInfo r) => ReplySample.grpc(r, upMid: upMid);
      if (response.hasUpTop()) {
        final top = response.upTop;
        top.ensureReplyControl().isUpTop = true;
        final pinned = [top];
        await engine.prune(pinned, sample, intro: intro?.call());
        if (pinned.isEmpty) {
          response.clearUpTop();
        } else {
          await engine.prune(top.replies, sample);
        }
      }
      await engine.prune(response.replies, sample, intro: intro?.call());
      for (final row in response.replies) {
        if (row.replies.isNotEmpty) await engine.prune(row.replies, sample);
      }

      if (skipEmptyPages && response.replies.isEmpty && !response.hasUpTop()) {
        final next = response.paginationReply.nextOffset;
        if (next.isNotEmpty && next != offset && !response.cursor.isEnd) {
          return mainList(
            type: type,
            oid: oid,
            rpid: rpid,
            mode: mode,
            offset: next,
            intro: intro,
          );
        }
      }
    }
    return res;
  }

  static Future<LoadingState<DetailListReply>> detailList({
    required int type,
    required int oid,
    required Int64 root,
    required Int64 rpid,
    required Mode mode,
    required String? offset,
    Map<Int64, ReplyInfo>? removed,
  }) async {
    final res = await GrpcReq.request(
      GrpcUrl.detailList,
      DetailListReq(
        oid: Int64(oid),
        type: Int64(type),
        root: root,
        rpid: rpid,
        scene: DetailListScene.REPLY,
        mode: mode,
        pagination: offset == null ? null : FeedPagination(offset: offset),
      ),
      DetailListReply.fromBuffer,
    );
    if (res case Success(:final response)) {
      final upMid = response.subjectControl.upMid;
      await ReplyFilter.instance.prune(
        response.root.replies,
        (r) => ReplySample.grpc(r, upMid: upMid.toInt()),
        onRemoved: (r) => removed?[r.id] = r,
      );
    }
    return res;
  }

  static Future<LoadingState<FoldListResp>> foldList({
    required int type,
    required int oid,
    required FeedPagination pagination,
    int? upMid,
  }) async {
    final res = await GrpcReq.request(
      GrpcUrl.foldList,
      FoldListReq(
        oid: Int64(oid),
        type: Int64(type),
        pagination: pagination,
      ),
      FoldListResp.fromBuffer,
    );
    if (res case Success(:final response)) {
      await ReplyFilter.instance.prune(
        response.replies,
        (r) => ReplySample.grpc(r, upMid: upMid),
      );
    }
    return res;
  }

  static Future<LoadingState<DialogListReply>> dialogList({
    required int type,
    required int oid,
    required Int64 root,
    required int dialog,
    required String? offset,
  }) async {
    final res = await GrpcReq.request(
      GrpcUrl.dialogList,
      DialogListReq(
        oid: Int64(oid),
        type: Int64(type),
        root: root,
        dialog: Int64(dialog),
        pagination: offset == null ? null : FeedPagination(offset: offset),
      ),
      DialogListReply.fromBuffer,
    );
    if (res case Success(:final response)) {
      final upMid = response.subjectControl.upMid;
      await ReplyFilter.instance.prune(
        response.replies,
        (r) => ReplySample.grpc(r, upMid: upMid.toInt()),
      );
    }
    return res;
  }

  static Future<LoadingState<SearchItemReply>> searchItem({
    required int page,
    required SearchItemType itemType,
    required int oid,
    required int type,
    String? keyword,
  }) {
    return GrpcReq.request(
      GrpcUrl.searchItem,
      SearchItemReq(
        cursor: SearchItemCursorReq(
          next: Int64(page),
          itemType: itemType,
        ),
        oid: Int64(oid),
        type: Int64(type),
        keyword: keyword,
      ),
      SearchItemReply.fromBuffer,
    );
  }

  static Future<LoadingState<TranslateReplyResp>> translateReply({
    required Int64 type,
    required Int64 oid,
    required Int64 rpid,
  }) {
    return GrpcReq.request(
      GrpcUrl.translateReply,
      TranslateReplyReq(
        type: type,
        oid: oid,
        rpids: [rpid],
      ),
      TranslateReplyResp.fromBuffer,
    );
  }
}
