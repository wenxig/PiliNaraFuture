import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/danmaku/application/playhead.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';

typedef _Submission = ({DanmakuElem item, VideoDanmaku receipt});

/// Confirmed sends on one part, scoped to this playback session. Neither the
/// original segment bytes nor an archived snapshot is changed. A subsequent
/// server copy with the same ID cannot create a second on-screen occurrence.
final class DanmakuSubmissions {
  final _items = <_Submission>[];
  final _ids = <String>{};
  static const _limit = 128;
  int _revision = 0;
  int get revision => _revision;

  void add(
    VideoDanmaku receipt, {
    required int positionMs,
    required String text,
    required int mode,
    required int fontSize,
    required int color,
    required bool colorful,
  }) {
    final id = receipt.id.toString();
    if (receipt.id <= 0 || !_ids.add(id)) return;
    if (_items.length == _limit) {
      _ids.remove(_items.removeAt(0).item.idStr);
    }
    final item = DanmakuElem(
      id: Int64(receipt.id),
      idStr: id,
      midHash: receipt.mid,
      progress: positionMs,
      content: text,
      mode: mode,
      fontsize: fontSize,
      color: color,
      colorful: colorful ? DmColorfulType.VipGradualColor : null,
      isSelf: true,
    );
    var at = _items.length;
    while (at > 0 && _items[at - 1].item.progress > positionMs) {
      at--;
    }
    _items.insert(at, (item: item, receipt: receipt));
    _revision++;
  }

  /// The interactive renderer consumes an ordered slice. Only copy references
  /// to local sends inside this interval, including ties at the seek target.
  Iterable<DanmakuElem> during(
    Iterable<DanmakuElem> remote,
    DanmakuRange range,
  ) sync* {
    var index = 0;
    while (index < _items.length &&
        _items[index].item.progress < range.startMs) {
      index++;
    }
    for (final item in remote) {
      if (_ids.contains(danmakuId(item))) continue;
      while (index < _items.length &&
          _items[index].item.progress <= item.progress) {
        final post = _items[index++];
        if (!post.receipt.recalled) yield post.item;
      }
      yield item;
    }
    while (index < _items.length &&
        _items[index].item.progress <= range.endMs) {
      final post = _items[index++];
      if (!post.receipt.recalled) yield post.item;
    }
  }

  /// The full-history timeline orders its window by (progress, ID) itself.
  Iterable<DanmakuElem> overlay(Iterable<DanmakuElem> remote) sync* {
    for (final post in _items) {
      if (!post.receipt.recalled) yield post.item;
    }
    for (final item in remote) {
      if (!_ids.contains(danmakuId(item))) yield item;
    }
  }
}
