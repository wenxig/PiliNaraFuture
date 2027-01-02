import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/audio/application/queue.dart';
import 'package:pilinarafuture/grpc/audio.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart';

/// Pagination carries only the cursor. The initial request also carries
/// the anchor and origin specified by the navigation request.
final class PlaylistSourceReader {
  const PlaylistSourceReader({
    required this.id,
    required this.from,
    this.extraId,
  });

  final Int64 id;
  final PlaylistSource from;
  final Int64? extraId;

  Future<LoadingState<PlaylistResp>> call(PlaylistQuery query) {
    final anchor = query.anchor;
    return AudioGrpc.audioPlayList(
      id: id,
      oid: anchor?.oid,
      subId: anchor?.subId,
      itemType: anchor?.itemType,
      from: anchor == null ? null : from,
      next: query.cursor,
      extraId: extraId,
      order: query.order,
    );
  }
}
