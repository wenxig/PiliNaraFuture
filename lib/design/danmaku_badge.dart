import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/widgets.dart';
import 'package:pilinarafuture/common/widgets/custom_icon.dart';

import 'package:pilinarafuture/domain/danmaku/metadata.dart';

/// The canvas only needs invalidation when the leading glyph changes.
final class DanmakuBadge extends VideoDanmaku
    with ChangeNotifier
    implements DanmakuLeadingIcon {
  DanmakuBadge({
    required super.id,
    required super.mid,
    super.like,
    super.isHot,
  });

  @override
  void setLike(bool liked, int count) {
    final changed = isLike != liked;
    super.setLike(liked, count);
    if (changed) notifyListeners();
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
}
