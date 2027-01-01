import 'package:pilinarafuture/models/home/rcmd/result.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/utils/id_utils.dart';

/// Tracks one recommendation cursor, including rejected items so a later
/// overlap cannot put a known unplayable clip straight back on screen.
final class ShortQueue {
  final _seen = <String>{};
  int _next = 0;
  int get next => _next;

  ShortsVideo? initial(String bvid, int? aid, String title, String? cover) {
    final id = aid ?? IdUtils.tryBv2av(bvid);
    if (bvid.isEmpty || id == null || !_seen.add(bvid)) return null;
    return ShortsVideo(
      bvid: bvid,
      aid: id,
      cid: null,
      title: title,
      cover: cover ?? '',
      duration: 0,
    );
  }

  List<ShortsVideo> append(List<RcmdVideoItemAppModel> page) {
    final fresh = <ShortsVideo>[];
    for (final item in page) {
      final bvid = item.bvid;
      if (item.goto != 'av' || bvid == null || bvid.isEmpty) continue;
      final id = item.aid ?? IdUtils.tryBv2av(bvid);
      if (id == null || !_seen.add(bvid)) continue;
      fresh.add(
        ShortsVideo(
          bvid: bvid,
          aid: id,
          cid: item.cid,
          title: item.title,
          cover: item.cover ?? '',
          duration: item.duration,
        ),
      );
    }
    _next++;
    return fresh;
  }
}
