import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';

/// The canvas only needs invalidation when the leading glyph changes.
final class DanmakuBadge extends VideoDanmaku
    with ChangeNotifier
    implements DanmakuLeadingIcon {
  DanmakuBadge({
    required super.cid,
    required super.account,
    required super.id,
    required super.mid,
    super.like,
    super.isHot,
  });

  // Allocate menu state only if a list row or the floating menu needs it.
  ValueNotifier<(bool, int, bool)>? _details;
  (bool, int, bool) get _snapshot => (isLike, like, recalled);
  ValueListenable<(bool, int, bool)> get details =>
      _details ??= ValueNotifier(_snapshot);
  @override
  void markRecalled() {
    super.markRecalled();
    _details?.value = _snapshot;
  }

  @override
  void setLike(bool liked, int count) {
    final changed = isLike != liked;
    super.setLike(liked, count);
    _details?.value = _snapshot;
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
