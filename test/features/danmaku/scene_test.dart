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
      final reversed = <String>[];
      expect(await pixels(scene, 2500, reversed), frame);
      expect(reversed, draw);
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
  for (final scale in [1.0, 2.0, 2.625, 3.0]) {
    test(
      'packed labels match isolated sprites at ${scale}x including fractional DPR',
      () async {
        const area = Size(320, 130);
        const opts = DanmakuOption(fontSize: 15);
        final many = [
          for (var i = 0; i < 32; i++)
            DanmakuElem(
              idStr: i.toString().padLeft(2, '0'),
              content: '测试文 $i',
              fontsize: 25,
              color: 0xbb0000 + i,
              mode: 1 + i % 6,
            ),
        ];
        final recorder = PictureRecorder();
        final reference = Canvas(recorder);
        for (final item in many) {
          final scene = FullDanmakuScene(opts, atlasScale: scale)
            ..replace([item])
            ..paint(reference, area, 2500);
          addTearDown(scene.dispose);
        }
        final picture = recorder.endRecording();
        final image = await picture.toImage(
          area.width.toInt(),
          area.height.toInt(),
        );
        final expected = (await image.toByteData())!.buffer.asUint8List();
        image.dispose();
        picture.dispose();
        final batched = FullDanmakuScene(opts, atlasScale: scale)
          ..replace(many);
        addTearDown(batched.dispose);
        final seen = <String>[];
        final actual = await pixels(batched, 2500, seen, size: area);
        expect(seen, many.map((e) => e.idStr));
        var largest = 0;
        var total = 0;
        for (var i = 0; i < actual.length; i++) {
          final delta = (actual[i] - expected[i]).abs();
          if (delta > largest) largest = delta;
          total += delta;
        }
        // Different texture coordinates can round a sampled channel by one.
        expect(largest, lessThanOrEqualTo(1));
        expect(total / actual.length, lessThan(.02));
      },
    );
  }
  test('texture pressure keeps actual glyphs, IDs and lateral movement inside the budget', () async {
    const budget = 1536 * 1024;
    final items = [
      for (var i = 0; i < 80; i++)
        DanmakuElem(
          idStr: '$i',
          content: 'Label $i',
          mode: 1,
          color: 0xffffff,
          fontsize: 25,
        ),
    ];
    final scene = FullDanmakuScene(options, atlasScale: 3, atlasBudget: budget)
      ..replace(items);
    addTearDown(scene.dispose);
    final seen = <String>[];
    final frame = await pixels(scene, 2500, seen);
    expect(scene.atlasBytes, inInclusiveRange(1, budget));
    expect(scene.renderingStats['minimumScale'], inInclusiveRange(1, 2.875));
    expect(scene.renderingStats['paragraphs'], 0);
    expect(seen, unorderedEquals(items.map((e) => e.idStr)));
    expect(frame.where((c) => c > 100).length, greaterThan(300));
    final later = await pixels(scene, 4500, []);
    expect(later.where((c) => c > 100).length, greaterThan(300));
    expect(later, isNot(equals(frame)));
    expect(await pixels(scene, 2500, []), frame);
    scene.replace([items.last]);
    await pixels(scene, 2500, []);
    expect(scene.atlasBytes, lessThanOrEqualTo(budget));
  });
  test(
    'repeated cross-page sprites keep ID, order and rewind pixels',
    () async {
      const opts = DanmakuOption(fontSize: 22, duration: 10);
      final items = [
        for (var i = 0; i < 160; i++)
          DanmakuElem(
            idStr: i.toString().padLeft(3, '0'),
            content: i.isOdd ? 'Repeat' : '${'z' * 33}$i',
            mode: i % 4 == 2 ? 6 : 1,
            fontsize: 25,
            color: 0xffffff,
          ),
      ];
      final scene = FullDanmakuScene(opts, atlasScale: 2)..replace(items);
      addTearDown(scene.dispose);
      final ids = <String>[];
      final drawing = await pixels(scene, 2500, ids);
      final stats = scene.renderingStats;
      expect(ids, items.map((e) => e.idStr));
      expect(stats['pages'], greaterThan(1));
      expect(stats['replicas'], greaterThan(0));
      expect(stats['batches'], lessThan(20));
      expect(stats['paragraphs'], 0);
      expect(drawing.any((v) => v > 0), isTrue);
      await pixels(scene, 6600, []);
      ids.clear();
      expect(await pixels(scene, 2500, ids), drawing);
      expect(ids, items.map((e) => e.idStr));
      final bytes = scene.atlasBytes;
      scene.replace([items.last]);
      await pixels(scene, 2500, []);
      expect(scene.atlasBytes, lessThan(bytes));
      expect(scene.renderingStats['replicas'], 0);
      scene.replace([]);
      expect(scene.atlasBytes, 0);
    },
  );

  test(
    'mixed densities preserve coordinates through rewind and eviction',
    () async {
      const opts = DanmakuOption(fontSize: 20, duration: 10);
      final items = [
        for (final n in [3, 70, 180])
          DanmakuElem(
            idStr: '$n',
            content: 'A' * n,
            mode: 1,
            fontsize: 25,
            color: 0xff9090,
          ),
      ];
      final scene = FullDanmakuScene(opts, atlasScale: 2)..replace(items);
      addTearDown(scene.dispose);
      final ids = <String>[];
      final frame = await pixels(scene, 3600, ids);
      expect(ids, ['180', '3', '70']);
      expect(scene.renderingStats['paragraphs'], 1);
      expect(scene.renderingStats['minimumScale'], inInclusiveRange(1, 1.5));
      expect(frame.any((byte) => byte > 0), isTrue);
      await pixels(scene, 6500, []);
      expect(await pixels(scene, 3600, []), frame);
    },
  );

  List<DanmakuElem> futureBurst() => [
    for (var i = 0; i < 320; i++)
      DanmakuElem(
        idStr: i.toString().padLeft(3, '0'),
        content: i.isOdd ? 'hello' : 'queued text at index $i',
        progress: 3500,
        mode: 1,
        fontsize: 25,
        color: 0xffffff,
      ),
  ];

  List<String> paintFrame(FullDanmakuScene scene, int ms) {
    final recorder = PictureRecorder();
    final ids = <String>[];
    scene.paint(Canvas(recorder), const Size(300, 150), ms, onDraw: ids.add);
    recorder.endRecording().dispose();
    return ids;
  }

  test('faster playback expands only the dense preparation window', () {
    var rate = 1.0;
    final items = futureBurst();
    for (final item in items) {
      item.progress = 10000;
    }
    final dense = FullDanmakuScene(
      options,
      atlasScale: 2,
      playbackRate: () => rate,
    )..replace(items);
    final sparse = FullDanmakuScene(
      options,
      atlasScale: 2,
      playbackRate: () => rate,
    )..replace(items.take(5));
    addTearDown(dense.dispose);
    addTearDown(sparse.dispose);
    for (final speed in [1.0, .5, double.nan, double.infinity, 2.0]) {
      rate = speed;
      expect(paintFrame(dense, 0), isEmpty);
      expect(dense.renderingStats['pending'], 0);
    }
    rate = 3;
    expect(paintFrame(sparse, 0), isEmpty);
    expect(sparse.renderingStats['pending'], 0);
    expect(paintFrame(dense, 0), isEmpty);
    expect(dense.renderingStats['pending'], isPositive);
    rate = 1;
    expect(paintFrame(dense, 100), isEmpty);
    expect(dense.renderingStats['pending'], 0);
    rate = 2;
    expect(paintFrame(dense, 2999), isEmpty);
    expect(dense.renderingStats['pending'], 0);
    expect(paintFrame(dense, 3000), isEmpty);
    expect(dense.renderingStats['pending'], isPositive);
    expect(paintFrame(dense, 10000), items.map((item) => item.idStr));
  });

  test('an interrupted queue revisits the future portion after a seek', () {
    final items = futureBurst();
    items.first.progress = 100;
    final scene = FullDanmakuScene(options, atlasScale: 2)..replace(items);
    addTearDown(scene.dispose);
    expect(paintFrame(scene, 0), isEmpty);
    expect(paintFrame(scene, 100), [items.first.idStr]);
    for (var i = 1; i < 500; i++) {
      expect(paintFrame(scene, 100 + i), [items.first.idStr]);
      if (scene.renderingStats['pending'] == 0) break;
    }
    expect(scene.renderingStats['pending'], 0);
    final bytes = scene.atlasBytes;
    expect(paintFrame(scene, 3500), items.map((item) => item.idStr));
    expect(scene.atlasBytes, bytes);
  });

  test('prepares a second unrelated burst under a shared budget', () {
    const budget = 5 * 1024 * 1024;
    final first = futureBurst();
    final second = futureBurst();
    for (final item in second) {
      item
        ..progress = 24000
        ..idStr = 'next${item.idStr}'
        ..content = 'new ${item.content}';
    }
    final scene = FullDanmakuScene(options, atlasScale: 2, atlasBudget: budget)
      ..replace([...first, ...second]);
    addTearDown(scene.dispose);
    expect(paintFrame(scene, 3500), first.map((e) => e.idStr));
    expect(scene.atlasBytes, greaterThanOrEqualTo(budget ~/ 2));
    expect(paintFrame(scene, 20500), isEmpty);
    // Initial ticks may still be scanning pages, before the first shape.
    expect(paintFrame(scene, 3500), first.map((e) => e.idStr));
    expect(paintFrame(scene, 20500), isEmpty);
    for (var i = 1; i < 500; i++) {
      expect(paintFrame(scene, 20500 + i), isEmpty);
      expect(scene.atlasBytes, lessThanOrEqualTo(budget));
      if (scene.renderingStats['pending'] == 0 && i > 50) break;
    }
    expect(scene.renderingStats['pending'], 0);
    final bytes = scene.atlasBytes;
    expect(bytes, greaterThan(0));
    expect(paintFrame(scene, 24000), second.map((e) => e.idStr));
    expect(scene.atlasBytes, bytes);
    expect(paintFrame(scene, 3500), first.map((e) => e.idStr));
    expect(scene.atlasBytes, lessThanOrEqualTo(budget));
  });

  test(
    'shared text keeps its IDs without pinning every obsolete page',
    () async {
      const budget = 12 * 1024 * 1024;
      final first = futureBurst();
      final second = futureBurst();
      for (final (i, item) in second.indexed) {
        item
          ..progress = 24000
          ..idStr = i.toString().padLeft(6, '0');
        if (i.isEven) item.content = 'new group at index $i';
      }
      final scene = FullDanmakuScene(
        options,
        atlasScale: 2,
        atlasBudget: budget,
      )..replace([...first, ...second]);
      addTearDown(scene.dispose);
      void prepareFirst() {
        for (var i = 0; i < 250; i++) {
          expect(paintFrame(scene, i), isEmpty);
        }
      }

      prepareFirst();
      final original = await pixels(scene, 5000, []);
      expect(scene.renderingStats['replicas'], isPositive);
      expect(scene.atlasBytes, greaterThanOrEqualTo(budget ~/ 2));
      for (var i = 0; i < 250; i++) {
        expect(paintFrame(scene, 20500 + i), isEmpty);
      }
      final before = scene.atlasBytes;
      final seen = <String>[];
      final frame = await pixels(scene, 25500, seen);
      expect(scene.atlasBytes, before);
      expect(scene.atlasBytes, lessThanOrEqualTo(budget));
      expect(scene.renderingStats['replicas'], isPositive);
      expect(seen, second.map((e) => e.idStr));
      expect(await pixels(scene, 25500, []), frame);
      prepareFirst();
      final replayed = <String>[];
      expect(await pixels(scene, 5000, replayed), original);
      expect(replayed, first.map((e) => e.idStr));
    },
  );

  test('prepares an ordered burst one page at a time without early draws', () {
    final items = futureBurst();
    final scene = FullDanmakuScene(options, atlasScale: 2)..replace(items);
    addTearDown(scene.dispose);
    expect(paintFrame(scene, 0), isEmpty);
    expect(scene.renderingStats['pending'], greaterThan(0));
    var pages = 0;
    for (var i = 1; i < 400; i++) {
      expect(paintFrame(scene, i), isEmpty);
      final stats = scene.renderingStats;
      expect(stats['pages'], inInclusiveRange(pages, pages + 1));
      pages = stats['pages']!.toInt();
      if (stats['pending'] == 0) break;
    }
    expect(scene.renderingStats['pending'], 0);
    expect(pages, greaterThan(1));
    expect(scene.renderingStats['replicas'], greaterThan(0));
    final bytes = scene.atlasBytes;
    expect(paintFrame(scene, 3500), items.map((e) => e.idStr));
    expect(scene.atlasBytes, bytes);
    expect(scene.renderingStats['batches'], lessThan(pages * 3));
    expect(scene.renderingStats['paragraphs'], 0);
  });

  test(
    'small media clock corrections keep pending shapes and exact rewind pixels',
    () async {
      final items = futureBurst();
      final warm = FullDanmakuScene(options, atlasScale: 2)..replace(items);
      final cold = FullDanmakuScene(options, atlasScale: 2)..replace(items);
      addTearDown(warm.dispose);
      addTearDown(cold.dispose);
      expect(paintFrame(warm, 100), isEmpty);
      final first = warm.renderingStats['pending']!;
      expect(first, greaterThan(0));
      expect(paintFrame(warm, 94), isEmpty);
      expect(warm.renderingStats['pending'], greaterThan(first));
      final ids = <String>[];
      final reference = await pixels(cold, 6800, []);
      expect(await pixels(warm, 6800, ids), reference);
      expect(warm.renderingStats['pending'], 0);
      expect(ids, items.map((e) => e.idStr));
      await pixels(warm, 8400, []);
      expect(await pixels(warm, 6800, []), reference);
    },
  );

  test(
    'retiring the last page spans frames without losing replay pixels',
    () async {
      final items = futureBurst();
      for (final item in items) {
        item.content = 'row ${item.idStr}';
      }
      final scene = FullDanmakuScene(options, atlasScale: 2)..replace(items);
      addTearDown(scene.dispose);
      int retired() => scene.renderingStats['retired']!.toInt();
      for (var i = 0; i < 500 && retired() == 0; i++) {
        expect(paintFrame(scene, i), isEmpty);
      }
      final pending = retired();
      expect(scene.renderingStats['pending'], 0);
      expect(pending, greaterThan(32));
      final ids = <String>[];
      final frame = await pixels(scene, 6500, ids);
      expect(ids, items.map((e) => e.idStr));
      expect(retired(), inInclusiveRange(pending - 32, pending - 1));
      for (var i = 0; i < pending && retired() > 0; i++) {
        final before = retired();
        paintFrame(scene, 6500 + i);
        expect(retired(), inInclusiveRange(before - 32, before - 1));
      }
      expect(retired(), 0);
      expect(await pixels(scene, 6500, []), frame);
    },
  );

  test(
    'a burst due mid-upload keeps its planned copies, batches and ID order',
    () async {
      final items = futureBurst();
      final ready = FullDanmakuScene(options, atlasScale: 2)..replace(items);
      final partial = FullDanmakuScene(options, atlasScale: 2)..replace(items);
      addTearDown(ready.dispose);
      addTearDown(partial.dispose);
      for (final scene in [ready, partial]) {
        for (var i = 0; i < 500; i++) {
          expect(paintFrame(scene, i), isEmpty);
          if (scene.atlasBytes == 0) continue;
          if (scene == partial || scene.renderingStats['pending'] == 0) break;
        }
      }
      expect(ready.renderingStats['pending'], 0);
      expect(partial.renderingStats['pending'], greaterThan(0));
      expect(partial.atlasBytes, inExclusiveRange(0, ready.atlasBytes));
      final ids = <String>[];
      final reference = await pixels(ready, 6200, []);
      expect(await pixels(partial, 6200, ids), reference);
      expect(ids, items.map((e) => e.idStr));
      expect(partial.atlasBytes, ready.atlasBytes);
      for (final key in [
        'pages',
        'replicas',
        'minimumScale',
        'batches',
        'paragraphs',
        'pending',
      ]) {
        expect(
          partial.renderingStats[key],
          ready.renderingStats[key],
          reason: key,
        );
      }
    },
  );

  test('a partial window never bulk uploads future or expired rows', () {
    for (final expired in [false, true]) {
      final items = futureBurst();
      if (!expired) {
        for (final item in items.skip(1)) {
          item.progress = 3600;
        }
      }
      final scene = FullDanmakuScene(options, atlasScale: 2)..replace(items);
      addTearDown(scene.dispose);
      for (var i = 100; i < 500 && scene.atlasBytes == 0; i++) {
        expect(paintFrame(scene, i), isEmpty);
      }
      expect(scene.renderingStats['pending'], greaterThan(0));
      expect(scene.renderingStats['pages'], 1);
      final bytes = scene.atlasBytes;
      expect(
        paintFrame(scene, expired ? 100000 : 3500),
        expired ? <String>[] : [items.first.idStr],
      );
      expect(scene.atlasBytes, bytes);
      expect(paintFrame(scene, 4500), items.map((e) => e.idStr));
    }
  });

  test('clearing an interrupted warmup releases all pending columns', () {
    final scene = FullDanmakuScene(options, atlasScale: 2)
      ..replace(futureBurst());
    addTearDown(scene.dispose);
    for (var i = 0; i < 450 && scene.renderingStats['retired'] == 0; i++) {
      paintFrame(scene, i);
    }
    expect(scene.renderingStats['retired'], greaterThan(0));
    scene.replace([]);
    expect(scene.renderingStats['retired'], 0);
    expect(scene.atlasBytes, 0);
    expect(paintFrame(scene, 3600), isEmpty);
  });

  test('seek, interruption and source change discard unfinished plans', () {
    final items = futureBurst();
    final scene = FullDanmakuScene(options, atlasScale: 2)..replace(items);
    addTearDown(scene.dispose);
    expect(paintFrame(scene, 0), isEmpty);
    expect(scene.renderingStats['pending'], greaterThan(0));
    expect(paintFrame(scene, -100), isEmpty);
    expect(scene.renderingStats['pending'], 0);
    for (var i = 0; i < 350 && scene.atlasBytes == 0; i++) {
      expect(paintFrame(scene, i), isEmpty);
    }
    expect(scene.atlasBytes, greaterThan(0));
    expect(scene.renderingStats['pending'], greaterThan(0));
    expect(paintFrame(scene, 3600), items.map((e) => e.idStr));
    expect(scene.renderingStats['pending'], 0);
    final fresh = futureBurst();
    for (final item in fresh) {
      item.content = 'new ${item.idStr}';
    }
    scene.replace(fresh);
    expect(paintFrame(scene, 0), isEmpty);
    expect(scene.renderingStats['pending'], greaterThan(0));
    scene.replace([]);
    expect(scene.renderingStats['pending'], 0);
    expect(paintFrame(scene, 3600), isEmpty);
    expect(scene.atlasBytes, 0);
  });

  test('lookahead respects visible textures, is incremental and never paints early', () async {
    final active = DanmakuElem(
      idStr: 'a',
      content: 'Live',
      mode: 5,
      fontsize: 25,
      color: 0xaaaaaa,
    );
    final items = [
      active,
      for (var i = 0; i < 50; i++)
        DanmakuElem(
          idStr: '$i',
          content: 'Future $i',
          mode: 1,
          progress: 4100,
          fontsize: 25,
        ),
    ];
    final scene = FullDanmakuScene(options, atlasScale: 2)..replace(items);
    addTearDown(scene.dispose);
    final frame = await pixels(scene, 0, []);
    final first = scene.atlasBytes;
    final seen = <String>[];
    for (var i = 0; i < 53 && scene.atlasBytes == first; i++) {
      expect(await pixels(scene, 650 + i * 16, seen), frame);
    }
    expect(seen, isNotEmpty);
    expect(seen, everyElement('a'));
    expect(scene.atlasBytes, greaterThan(first));
    expect(scene.renderingStats['pages'], lessThanOrEqualTo(5));
    seen.clear();
    await pixels(scene, 4200, seen);
    expect(seen, unorderedEquals(items.map((e) => e.idStr)));
    expect(await pixels(scene, 0, []), frame);
    scene.replace([active]);
    expect(scene.atlasBytes, first);
  });
}
