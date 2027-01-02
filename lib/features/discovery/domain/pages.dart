import 'package:pilinarafuture/models/model_hot_video_item.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_rank/pgc_rank_item_model.dart';

class HotVideoListData {
  const HotVideoListData({
    required this.list,
    required this.noMore,
    required this.rawCount,
  });

  final List<HotVideoItemModel> list;
  final bool noMore;
  final int rawCount;
}

sealed class RankEntry {
  const RankEntry();
}

final class RankedVideo extends RankEntry {
  const RankedVideo(this.item);
  final HotVideoItemModel item;
}

final class RankedSeries extends RankEntry {
  const RankedSeries(this.item);
  final PgcRankItemModel item;
}
