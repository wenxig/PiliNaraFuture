import 'dart:ui';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/features/danmaku/rendering/scene.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';

List<DanmakuElem> records() => [
  for (var i = 1; i <= 8; i++)
    DanmakuElem(
      idStr: '$i',
      content: i == 7
          ? '[0,0,"0.4-0.8",5,"Path",22,0,500,40,4000,0,1,"",1,"M0,0L480,60"]'
          : 'Text ${i % 3}',
      progress: 10,
      mode: i == 8 ? 5 : i,
      fontsize: i == 5 ? 18 : 25,
      color: 0xae12fe + i,
      colorful: i == 5 ? DmColorfulType.VipGradualColor : null,
    ),
];

Future<Uint8List> pixels(
  FullDanmakuScene scene,
  int ms,
  List<String> drawn, {
  Size size = const Size(300, 150),
}) async {
  final recorder = PictureRecorder();
  scene.paint(Canvas(recorder), size, ms, onDraw: drawn.add);
  final picture = recorder.endRecording();
  final image = await picture.toImage(size.width.toInt(), size.height.toInt());
  final data = await image.toByteData();
  image.dispose();
  picture.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  const options = DanmakuOption();
  test(
    'mixed batches preserve draw order, seek, resize and window replacement',
    () async {
      final scene = FullDanmakuScene(options, atlasScale: 2)
        ..replace(records());
      addTearDown(scene.dispose);
      final draw = <String>[];
      final frame = await pixels(scene, 2500, draw);
      expect(frame.any((byte) => byte > 0), isTrue);
      expect(draw, ['1', '2', '3', '4', '5', '6', '7', '8']);
      final bytes = scene.atlasBytes;
      expect(bytes, greaterThan(0));
      expect(await pixels(scene, 2900, []), isNot(equals(frame)));
      expect(scene.atlasBytes, bytes);
      await pixels(scene, 3050, [], size: const Size(100, 240));
      expect(await pixels(scene, 2500, []), frame);
      scene.replace([]);
      expect(scene.atlasBytes, 0);
      expect(
        (await pixels(scene, 2500, [])).every((byte) => byte == 0),
        isTrue,
      );
      scene.replace(records());
      expect(await pixels(scene, 2500, []), frame);
    },
  );

  test('atlas exhaustion draws real text through the paragraph path', () async {
    final reference = FullDanmakuScene(options)..replace(records());
    final limited = FullDanmakuScene(options, atlasScale: 2, atlasBudget: 1)
      ..replace(records());
    addTearDown(reference.dispose);
    addTearDown(limited.dispose);
    final seen = <String>[];
    expect(
      await pixels(limited, 2345, seen),
      await pixels(reference, 2345, []),
    );
    expect(limited.atlasBytes, 0);
    expect(seen, ['1', '2', '3', '4', '5', '6', '7', '8']);
  });

  test(
    'a paused player repaints after archive replacement without a clock event',
    () {
      final clock = ValueNotifier(0);
      final scene = FullDanmakuScene(options);
      addTearDown(clock.dispose);
      addTearDown(scene.dispose);
      final before = FullDanmakuPainter(scene, clock);
      expect(FullDanmakuPainter(scene, clock).shouldRepaint(before), isFalse);
      scene.replace(records());
      expect(FullDanmakuPainter(scene, clock).shouldRepaint(before), isTrue);
    },
  );
}
