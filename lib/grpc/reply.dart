import 'package:dio/dio.dart';
import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart';
import 'package:pilinarafuture/grpc/grpc_req.dart';
import 'package:pilinarafuture/grpc/url.dart';

class ReplyGrpc {
  const ReplyGrpc();

  Future<LoadingState<MainListReply>> mainList(
    MainListReq query,
    CancelToken? token,
  ) => GrpcReq.request(
    GrpcUrl.mainList,
    query,
    MainListReply.fromBuffer,
    cancelToken: token,
  );

  Future<LoadingState<DetailListReply>> detailList(
    DetailListReq query,
    CancelToken? token,
  ) => GrpcReq.request(
    GrpcUrl.detailList,
    query,
    DetailListReply.fromBuffer,
    cancelToken: token,
  );

  Future<LoadingState<FoldListResp>> foldList(
    FoldListReq query,
    CancelToken? token,
  ) => GrpcReq.request(
    GrpcUrl.foldList,
    query,
    FoldListResp.fromBuffer,
    cancelToken: token,
  );

  Future<LoadingState<DialogListReply>> dialogList(
    DialogListReq query,
    CancelToken? token,
  ) => GrpcReq.request(
    GrpcUrl.dialogList,
    query,
    DialogListReply.fromBuffer,
    cancelToken: token,
  );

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
