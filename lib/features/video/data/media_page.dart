import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/video/application/media_queue.dart';
import 'package:pilinarafuture/http/user.dart';

final class MediaPageReader {
  const MediaPageReader({
    required this.type,
    required this.id,
    required this.sort,
  });
  final Object type;
  final Object id;
  final Object sort;

  Future<LoadingState<MediaRows>> call(MediaPage page) async {
    final result = await UserHttp.getMediaList(
      type: type,
      bizId: id,
      sortField: sort,
      ps: MediaQueue.pageSize,
      direction: page.earlier,
      pn: page.number,
      oid: page.anchor,
      otype: page.type,
      desc: page.descending,
      withCurrent: page.withCurrent,
    );
    return result.mapSuccess((value) => value.mediaList);
  }
}
