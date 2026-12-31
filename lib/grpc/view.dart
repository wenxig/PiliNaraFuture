import 'package:pilinarafuture/grpc/bilibili/app/viewunite/v1.pb.dart'
    show ViewReq, ViewReply;
import 'package:pilinarafuture/grpc/grpc_req.dart';
import 'package:pilinarafuture/grpc/url.dart';
import 'package:pilinarafuture/domain/loading_state.dart';

abstract final class ViewGrpc {
  static Future<LoadingState<ViewReply>> view({
    required String bvid,
  }) {
    return GrpcReq.request(
      GrpcUrl.view,
      ViewReq(bvid: bvid),
      ViewReply.fromBuffer,
    );
  }
}
