import 'dart:convert';
import 'dart:io';

import 'package:fixnum/fixnum.dart';

import 'package:pilinarafuture/features/danmaku/application/viewer.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';

/// Offline comparison. Same synthetic inputs, alternating order, verified
/// content and sender flags outside the timer. No filesystem or network I/O.
List<DanmakuElem> _roundTrip(List<DanmakuElem> source) {
  final copied = [
    for (final e in source) DanmakuElem.fromBuffer(e.writeToBuffer()),
  ];
  for (final e in copied) {
    e.isSelf = e.midHash == 'self';
  }
  return copied;
}

void main() {
  final cases = <Object>[];
  for (final size in [1000, 3000, 6000]) {
    final source = [
      for (var i = 0; i < size; i++)
        DanmakuElem(
          id: Int64(i + 1),
          idStr: (i + 1).toString(),
          content: '第$i条弹幕，重复的文字也有独立的标识',
          midHash: i % 100 == 0 ? 'self' : 'sender$i',
          progress: i * 50,
          color: 0xffffff,
          mode: 1,
          fontsize: 25,
          weight: 6,
          attr: 4,
          likeCount: Int64(i % 13),
        ),
    ];
    final rounds = [<int>[], <int>[]];
    for (var pass = 0; pass < 14; pass++) {
      final outputs = <List<DanmakuElem>>[];
      for (final n in pass.isEven ? [0, 1] : [1, 0]) {
        final watch = Stopwatch()..start();
        final items = n == 0
            ? _roundTrip(source)
            : viewerDanmaku(source, 'self');
        watch.stop();
        if (pass >= 3) rounds[n].add(watch.elapsedMicroseconds);
        outputs.add(items);
      }
      for (var i = 0; i < size; i++) {
        final a = outputs[0][i], b = outputs[1][i];
        if (a.id != b.id ||
            a.idStr != b.idStr ||
            a.progress != b.progress ||
            a.content != b.content ||
            a.isSelf != b.isSelf ||
            source[i].hasIsSelf()) {
          throw StateError('Message mismatch at $i');
        }
      }
    }
    cases.add({
      'elements': size,
      'roundTripUs': rounds.first,
      'viewerUs': rounds.last,
    });
  }
  stdout.writeln(
    const JsonEncoder.withIndent(
      '  ',
    ).convert({'warmup': 3, 'measured': 11, 'selfEvery': 100, 'cases': cases}),
  );
}
