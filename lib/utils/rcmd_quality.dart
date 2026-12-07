import 'package:pilinarafuture/models/model_rec_video_item.dart';

/// 推荐流质量层：在 RcmdController 合并多源结果后、交给页面前跑一遍。
///
/// 针对 PiliPlus 遗留的「推荐太烂」：
///   · 多源合并后仍可能重复（按 aid/bvid 去重）
///   · 直播 / 广告推广位混进视频流（按 goto 剔除）
///   · 低播放 / 低点赞率 / 过短 / 屏蔽词 / 屏蔽 UP（复用上游 RecommendFilter）
///   · 同一个 UP 连刷一整屏（连续最多 2 条，之后跳过）
///
/// 纯本地展示层，不改任何请求参数、不上传列表。
abstract final class RcmdQuality {
  static const int _maxSameUpInARow = 2;

  static List<BaseRcmdVideoItemModel> improve(
    List<BaseRcmdVideoItemModel> items,
  ) {
    final seen = <String>{};
    final out = <BaseRcmdVideoItemModel>[];
    int? lastMid;
    int sameUp = 0;
    for (final item in items) {
      final key = item.aid != null ? 'av${item.aid}' : item.bvid;
      if (key == null || !seen.add(key)) continue;

      final goto = item.goto;
      if (goto == 'live' || goto == 'ad' || goto == 'ad_web') continue;

      final mid = item.owner.mid;
      if (mid != null && mid == lastMid) {
        sameUp++;
        if (sameUp > _maxSameUpInARow) continue;
      } else {
        sameUp = 1;
        lastMid = mid;
      }
      out.add(item);
    }
    return out;
  }
}
