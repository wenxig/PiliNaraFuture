import 'package:pilinarafuture/models/model_rec_video_item.dart';

typedef Recommendation = BaseRcmdVideoItemModel;

/// Interleave by the user's source priority, regardless of completion order.
List<Recommendation> mixSources(List<List<Recommendation>> sources) {
  final result = <Recommendation>[];
  final order = RecommendationOrder();
  for (var i = 0; ; i++) {
    var finished = true;
    for (final items in sources) {
      if (i >= items.length) continue;
      finished = false;
      final item = items[i];
      if (order.accept(item)) result.add(item);
    }
    if (finished) return result;
  }
}

/// Track both identifiers because the same video can be delivered with only
/// one. Non-video targets must not accidentally claim a video's numeric ID.
final class RecommendationOrder {
  final _ids = <(String?, int)>{};
  final _bvids = <String>{};
  int? _last;
  int _run = 0;

  bool accept(Recommendation item) {
    final kind = item.goto;
    if (kind == 'live' || kind == 'ad' || kind == 'ad_web') return false;
    final id = kind == 'bangumi' || kind == 'picture'
        ? item.param ?? item.aid
        : item.aid;
    final bvid = kind == 'av' || kind == null ? item.bvid : null;
    final named = bvid != null && bvid.isNotEmpty;
    if (id == null && !named) return false;
    if ((id != null && _ids.contains((kind, id))) ||
        (named && _bvids.contains(bvid))) {
      return false;
    }
    final mid = item.owner.mid;
    final run = mid != null && mid > 0 && mid == _last ? _run + 1 : 1;
    if (run > 2) return false;
    _run = run;
    _last = mid;
    if (id != null) _ids.add((kind, id));
    if (named) _bvids.add(bvid);
    return true;
  }
}
