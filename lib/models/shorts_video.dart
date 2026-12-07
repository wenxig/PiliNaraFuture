/// Shorts 流里的单条视频。
///
/// 只有经过 [ShortsGate.confirm] 确认竖屏的条目才会被放进列表。
class ShortsVideo {
  const ShortsVideo({
    required this.bvid,
    required this.aid,
    required this.cid,
    required this.title,
    required this.cover,
    required this.duration,
  });

  final String bvid;
  final int aid;
  final int? cid;
  final String title;
  final String cover;
  final int duration;

  @override
  bool operator ==(Object other) => other is ShortsVideo && other.bvid == bvid;

  @override
  int get hashCode => bvid.hashCode;
}
