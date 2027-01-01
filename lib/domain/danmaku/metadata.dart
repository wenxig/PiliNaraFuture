sealed class DanmakuExtra {
  Object get mid;
  Object get id;

  const DanmakuExtra();
}

base class VideoDanmaku extends DanmakuExtra {
  @override
  final int id;
  @override
  final String mid;

  final int cid;
  final int account;
  bool _recalled = false;
  bool get recalled => _recalled;
  void markRecalled() => _recalled = true;
  int like;

  final bool isHot;
  bool _isLike = false;
  bool get isLike => _isLike;
  bool hasLikeStats = false;

  // A confirmed user action takes precedence over any outstanding stats request.
  void setLike(bool liked, int count) {
    hasLikeStats = true;
    like = count < 0 ? 0 : count;
    _isLike = liked;
  }

  VideoDanmaku({
    required this.cid,
    required this.account,
    required this.id,
    required this.mid,
    this.like = 0,
    this.isHot = false,
  });
}

final class LiveDanmaku extends DanmakuExtra {
  @override
  final Object id;
  @override
  final int mid;

  final int dmType;

  final Object ts;
  final Object ct;

  const LiveDanmaku({
    required this.id,
    required this.mid,
    required this.dmType,
    required this.ts,
    required this.ct,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'mid': mid,
    'dm_type': dmType,
    'ts': ts,
    'ct': ct,
  };
}
