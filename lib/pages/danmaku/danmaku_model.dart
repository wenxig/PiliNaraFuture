import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/widgets.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';

sealed class DanmakuExtra {
  Object get mid;
  Object get id;

  const DanmakuExtra();
}

class VideoDanmaku extends DanmakuExtra
    with ChangeNotifier
    implements DanmakuLeadingIcon {
  @override
  final int id;
  @override
  final String mid;

  int like;

  final bool isHot;
  bool _isLike = false;
  bool get isLike => _isLike;
  bool hasLikeStats = false;

  // A confirmed user action takes precedence over any outstanding stats request.
  void setLike(bool liked, int count) {
    hasLikeStats = true;
    like = count < 0 ? 0 : count;
    if (_isLike == liked) return;
    _isLike = liked;
    notifyListeners();
  }

  @override
  ({IconData icon, Color color})? get leadingIcon {
    if (!isHot && !isLike) return null;
    return (
      icon: isLike
          ? CustomIcons.player_dm_tip_like_solid
          : CustomIcons.player_dm_tip_like,
      color: isHot ? const Color(0xffffd700) : const Color(0xffffffff),
    );
  }

  VideoDanmaku({
    required this.id,
    required this.mid,
    this.like = 0,
    this.isHot = false,
  });
}

class LiveDanmaku extends DanmakuExtra {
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
