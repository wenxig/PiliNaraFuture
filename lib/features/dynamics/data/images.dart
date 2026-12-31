import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/http/transport/response.dart';
import 'package:pilinarafuture/models/dynamics/result.dart'
    show PicModel, FilePicModel, OpusPicModel;
import 'package:pilinarafuture/models_new/upload_bfs/data.dart';
import 'package:pilinarafuture/observability/performance.dart';

typedef PublicationImage = Map<String, dynamic>;

/// A single submission owns its uploads. Preserve the user's image order,
/// including remote images that an edit can reuse without a new upload.
final class PublicationImages {
  PublicationImages({this._upload = _send});
  final Future<LoadingState<UploadBfsResData>> Function(
    String path,
    CancelToken token,
  )
  _upload;
  final _cancel = CancelToken();
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);
  static Future<LoadingState<UploadBfsResData>> _send(
    String path,
    CancelToken token,
  ) => MsgHttp.uploadBfs(
    path: path,
    category: 'daily',
    biz: 'new_dyn',
    cancelToken: token,
  );

  void cancel() {
    if (!_cancel.isCancelled) _cancel.cancel();
  }

  Future<LoadingState<List<PublicationImage>>> prepare(
    Iterable<PicModel> pictures,
  ) => observeLoad(Operation.imageUpload, () async {
    if (_cancel.isCancelled) return _cancelled;
    try {
      final rows = await Future.wait(pictures.map(_resolve), eagerError: true);
      if (_cancel.isCancelled) return _cancelled;
      return Success(rows);
    } on Failure catch (failure) {
      if (_cancel.isCancelled) return _cancelled;
      cancel();
      return failure;
    } catch (_) {
      if (_cancel.isCancelled) return _cancelled;
      cancel();
      return const Failure(null, kind: FailureKind.unavailable);
    }
  });

  Future<PublicationImage> _resolve(PicModel image) async {
    if (_cancel.isCancelled) throw _cancelled;
    switch (image) {
      case OpusPicModel():
        return image.toJson();
      case FilePicModel(:final path):
        final data = (await _upload(path, _cancel)).data;
        if (data.imageUrl?.isNotEmpty != true) throw malformedResponse();
        return {
          'img_width': data.imageWidth,
          'img_height': data.imageHeight,
          'img_size': data.imgSize,
          'img_src': data.imageUrl,
        };
    }
  }
}
