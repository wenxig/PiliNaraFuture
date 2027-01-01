import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';

/// The cache and archive own the original protobufs. Playback treats shared
/// entries as read-only, just like the merge worker's pass-through path.
List<DanmakuElem> viewerDanmaku(List<DanmakuElem> source, String? sender) {
  if (sender == null) return source;
  List<DanmakuElem>? tagged;
  for (var i = 0; i < source.length; i++) {
    final item = source[i];
    final self = item.midHash == sender;
    if (self == item.isSelf) continue;
    tagged ??= source.toList(growable: false);
    tagged[i] = item.deepCopy()..isSelf = self;
  }
  return tagged ?? source;
}
