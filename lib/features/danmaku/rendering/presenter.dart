import 'dart:collection';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/danmaku/rendering/special.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';
import 'package:pilinarafuture/models/user/danmaku_rule.dart';
import 'package:pilinarafuture/settings/danmaku_merge.dart';
import 'package:pilinarafuture/utils/danmaku_utils.dart';

/// Resolve metadata and policy on every pass, including after a recall or a
/// rule change. Keep the immutable content of recently visible occurrences so
/// a scrub can reuse their existing text images. No server metadata is copied.
final class DanmakuPresenter {
  DanmakuPresenter(this.metadataFor);
  final VideoDanmaku Function(DanmakuElem) metadataFor;
  final _cache =
      LinkedHashMap<DanmakuElem, TimedDanmaku<DanmakuExtra>>.identity();
  static const _limit = 4096;
  (DanmakuCountStyle, bool, bool)? _appearance;

  Iterable<TimedDanmaku<DanmakuExtra>> prepare(
    Iterable<DanmakuElem> items, {
    required DanmakuCountStyle style,
    required RuleFilter? filter,
    required int minWeight,
    required bool blockColorful,
    required bool showVip,
  }) sync* {
    final appearance = (style, blockColorful, showVip);
    if (_appearance != appearance) {
      _appearance = appearance;
      _cache.clear();
    }
    final preferred = switch (style.position) {
      0 => DanmakuCountPosition.hidden,
      2 => DanmakuCountPosition.tail,
      _ => DanmakuCountPosition.head,
    };
    for (final e in items) {
      if ((e.hasWeight() || !e.isSelf) && e.weight < minWeight ||
          !e.isSelf && filter != null && filter.remove(e)) {
        continue;
      }
      final metadata = metadataFor(e);
      if (metadata.recalled) continue;
      final known = _cache[e];
      if (known != null && identical(known.content.extra, metadata)) {
        yield known;
        continue;
      }
      final count = style.displayCount(e.count);
      final content = e.mode == 7
          ? decodeSpecial<DanmakuExtra>(e, extra: metadata)
          : DanmakuContentItem<DanmakuExtra>(
              e.content,
              color: blockColorful
                  ? Colors.white
                  : DmUtils.decimalToColor(e.color),
              type: DmUtils.getPosition(e.mode),
              reverse: e.mode == 6,
              isColorful:
                  showVip && e.colorful == DmColorfulType.VipGradualColor,
              count: count,
              countPosition: count == null
                  ? DanmakuCountPosition.hidden
                  : preferred,
              isSmall: e.fontsize == smallDanmakuFontSize,
              fontScale: style.fontScaleFor(e.count),
              selfSend: e.isSelf,
              extra: metadata,
            );
      if (content == null) continue;
      final id = danmakuId(e);
      final Object identity = id.isEmpty ? Object() : id;
      final cue = (
        key: (
          identity,
          e.progress,
          e.mode,
          count,
          content.fontScale,
          content.countPosition,
        ),
        startMs: e.progress,
        content: content,
      );
      if (_cache.length >= _limit) _cache.remove(_cache.keys.first);
      _cache[e] = cue;
      yield cue;
    }
  }
}
