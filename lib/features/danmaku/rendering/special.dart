import 'dart:ui';

import 'package:canvas_danmaku/canvas_danmaku.dart';

import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';

SpecialDanmakuContentItem<T>? decodeSpecial<T>(DanmakuElem e, {T? extra}) {
  final raw = specialArguments(e.content);
  if (raw == null) return null;
  try {
    return SpecialDanmakuContentItem<T>.fromList(
      Color(0xff000000 | e.color),
      e.fontsize.toDouble(),
      raw,
      videoX: 672,
      videoY: 438,
      extra: extra,
    );
  } catch (_) {
    // Invalid coordinates or gradient fields must not drop other cues.
    return null;
  }
}
