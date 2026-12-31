import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/models_new/pagelist/page_item.dart';

Future<int?> resolveVideoCid({Object? aid, Object? bvid, int? part}) async =>
    (await resolveVideoPart(aid: aid, bvid: bvid, part: part))?.cid;

Future<PageItem?> resolveVideoPart({
  Object? aid,
  Object? bvid,
  int? part,
  int? cid,
}) async {
  final result = await SearchHttp.videoPart(
    aid: aid,
    bvid: bvid,
    part: part,
    cid: cid,
  );
  if (result case final Failure error) error.toast();
  return result.dataOrNull;
}
