import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/rendering/scene.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/observability/report.dart';

/// Compare steady movement in either direction within a known set of cues.
/// Measures recording draw commands on the host. No video, GPU readback,
/// texture construction or wall-clock animation pacing in the timed loop.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final count in [1000, 2500, 5000]) {
    test('record forward and backward frames for $count distinct IDs', () {
      const options = DanmakuOption(duration: 6, staticDuration: 6);
      final records = List.generate(
        count,
        (i) => DanmakuElem(
          idStr: (10000 + i).toString(),
          content: 'text ${i % 96}',
          mode: i % 6 + 1,
          progress: 20000,
          fontsize: 25,
          color: 0xffffff,
        ),
      );
      final scene = FullDanmakuScene(options, atlasScale: 2)..replace(records);
      addTearDown(scene.dispose);
      void paint(int ms, {void Function(String)? onDraw}) {
        final recorder = PictureRecorder();
        scene.paint(Canvas(recorder), const Size(640, 360), ms, onDraw: onDraw);
        recorder.endRecording().dispose();
      }

      final expected = records.map((e) => e.idStr).toList();
      void check(int ms) {
        final ids = <String>[];
        paint(ms, onDraw: ids.add);
        expect(ids, orderedEquals(expected));
        expect(scene.renderingStats['paragraphs'], 0);
      }

      check(22000);
      final bytes = scene.atlasBytes;
      expect(bytes, isPositive);
      for (var pass = 0; pass <= 8; pass++) {
        for (final forward in [pass.isEven, pass.isOdd]) {
          final start = forward ? 22000 : 23000;
          check(start);
          final watch = Stopwatch();
          final samples = <int>[];
          for (var step = 1; step <= 90; step++) {
            final ms = start + (forward ? 11 : -11) * step;
            watch
              ..reset()
              ..start();
            paint(ms);
            watch.stop();
            samples.add(watch.elapsedMicroseconds);
            expect(scene.activeCount, count);
          }
          check(start + (forward ? 990 : -990));
          expect(scene.atlasBytes, bytes);
          if (pass == 0) continue;
          final report = {
            'system': Platform.operatingSystem,
            'ids': count,
            'pass': pass,
            'forward': forward,
            'atlasBytes': bytes,
            'frameUs': Distribution(samples),
          };
          // ignore: avoid_print
          print('PNF_REWIND ${jsonEncode(report)}');
        }
      }
    });
  }
}
