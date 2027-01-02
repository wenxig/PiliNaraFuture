import 'dart:convert';
import 'dart:ui';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/rendering/scene.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/observability/report.dart';

/// Two unrelated bursts in the same scene. Step the media clock at 60 ticks
/// per second of simulated wall time and inspect the first due paint. This
/// measures synchronous recording, not frame presentation or GPU latency.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const starts = [12000, 32000];
  const count = 5000;
  final groups = [
    for (final start in starts)
      List.generate(
        count,
        (i) => DanmakuElem(
          idStr: '${start}_${i + 10000}',
          content: i.isOdd ? 'Repeat $start' : 'msg ${i + 10000}-$start',
          mode: i % 6 + 1,
          progress: start,
          fontsize: 25,
          color: 0xffffff,
        ),
      ),
  ];
  const options = DanmakuOption(duration: 6, staticDuration: 6);
  final ids = [for (final group in groups) group.map((e) => e.idStr).toList()];
  test(
    'one scene prepares distinct groups at playback rates of 1, 2 and 3',
    () {
      for (var pass = 0; pass <= 6; pass++) {
        for (var i = 0; i < 3; i++) {
          final rate = 1 + (i + pass) % 3;
          final scene = FullDanmakuScene(
            options,
            atlasScale: 3,
            playbackRate: rate.toDouble,
          )..replace(groups.expand((e) => e));
          final timer = Stopwatch();
          int paint(int ms, {List<String>? seen}) {
            final recorder = PictureRecorder();
            final canvas = Canvas(recorder);
            timer
              ..reset()
              ..start();
            scene.paint(canvas, const Size(640, 360), ms, onDraw: seen?.add);
            recorder.endRecording().dispose();
            timer.stop();
            return timer.elapsedMicroseconds;
          }

          try {
            for (final (index, start) in starts.indexed) {
              final prepare = <int>[];
              for (var tick = 630 ~/ rate; tick > 0; tick--) {
                prepare.add(paint(start - (tick * rate * 1000 / 60).round()));
                expect(scene.activeCount, 0);
              }
              final before = scene.renderingStats;
              final beforeBytes = scene.atlasBytes;
              final firstUs = paint(start);
              final after = scene.renderingStats;
              expect(scene.activeCount, count);
              expect(scene.atlasBytes, lessThanOrEqualTo(96 * 1024 * 1024));
              for (final offset in [2500, 1000, 0]) {
                final seen = <String>[];
                paint(start + offset, seen: seen);
                expect(seen, orderedEquals(ids[index]));
              }
              final dueBytes = scene.atlasBytes;
              paint(start + 6000);
              expect(scene.activeCount, 0);
              if (pass == 0) continue;
              final report = {
                'pass': pass,
                'rate': rate,
                'group': index + 1,
                'ids': count,
                'beforeBytes': beforeBytes,
                'afterBytes': dueBytes,
                'beforePages': before['pages'],
                'beforePending': before['pending'],
                'pages': after['pages'],
                'paragraphs': after['paragraphs'],
                'minimumScale': after['minimumScale'],
                'batches': after['batches'],
                'prepareUs': Distribution(prepare),
                'firstUs': firstUs,
              };
              // ignore: avoid_print
              print('PNF_LOOKAHEAD ${jsonEncode(report)}');
            }
          } finally {
            scene.dispose();
          }
        }
      }
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
