import 'dart:typed_data';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Cue = TimedDanmaku<String>;
_Cue _cue(
  int ms,
  String key, {
  DanmakuItemType type = DanmakuItemType.scroll,
  bool reverse = false,
  String? text,
}) => (
  key: key,
  startMs: ms,
  content: DanmakuContentItem<String>(
    text ?? key,
    type: type,
    extra: key,
    reverse: reverse,
  ),
);

final class _Canvas {
  _Canvas(this.tester);
  final WidgetTester tester;
  late DanmakuController<String> controller;
  final key = GlobalKey();

  Future<void> mount({
    Size size = const Size(320, 180),
    DanmakuOption options = const DanmakuOption(
      duration: 4,
      staticDuration: 2,
      fontSize: 12,
      strokeWidth: 0,
    ),
  }) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: Center(
          child: RepaintBoundary(
            key: key,
            child: SizedBox.fromSize(
              size: size,
              child: DanmakuScreen<String>(
                createdController: (value) => controller = value..pause(),
                option: options,
                size: size,
              ),
            ),
          ),
        ),
      ),
    ),
  );
  Future<void> show(
    int ms,
    Iterable<_Cue> batch, {
    bool replace = true,
    double rate = 1,
  }) async {
    controller.present(
      DanmakuBatch(positionMs: ms, rate: rate, replace: replace, cues: batch),
    );
    await tester.pump();
  }

  Iterable<DanmakuItem<String>> get scrolling =>
      controller.scrollDanmaku.expand((lane) => lane);
  List<(int, String?, double)> get positions => [
    for (final (index, lane) in controller.scrollDanmaku.indexed)
      for (final entry in lane) (index, entry.content.extra, entry.xPosition),
    for (final (index, entry) in controller.staticDanmaku.indexed)
      if (entry != null) (index, entry.content.extra, entry.xPosition),
  ];

  Future<Uint8List> pixels() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return (await tester.runAsync(() async {
      final image = await boundary.toImage();
      try {
        return (await image.toByteData())!.buffer.asUint8List();
      } finally {
        image.dispose();
      }
    }))!;
  }
}

void main() {
  testWidgets(
    'continuous, direct, forward and reverse seeks share pixels, lanes and hit targets',
    (tester) async {
      final canvas = _Canvas(tester);
      await canvas.mount();
      final List<_Cue> cues = [
        _cue(0, 'first'),
        _cue(250, 'second'),
        _cue(470, 'third', reverse: true),
        _cue(600, 'top', type: DanmakuItemType.top),
        _cue(700, 'bottom', type: DanmakuItemType.bottom),
        _cue(730, 'copy', text: 'first'),
        (
          key: 'motion',
          startMs: 820,
          content: SpecialDanmakuContentItem<String>.fromList(
            const Color(0xff00ff00),
            13,
            [
              0,
              0,
              '0.5-1',
              4,
              'path',
              0,
              0,
              1,
              1,
              3000,
              100,
              1,
              '',
              0,
              'M0,0L336,438L672,0',
            ],
          ),
        ),
        _cue(1950, 'future'),
      ];
      await canvas.show(0, cues.take(1));
      for (var ms = 100; ms <= 1900; ms += 100) {
        await canvas.show(
          ms,
          cues.where((e) => e.startMs > ms - 100 && e.startMs <= ms),
          replace: false,
        );
      }
      final original = canvas.positions;
      expect(original, hasLength(6));
      expect(canvas.controller.specialDanmaku, hasLength(1));
      final pixels = await canvas.pixels();
      expect(pixels.any((e) => e != 0), isTrue);
      final first = canvas.scrolling.first;
      final image = first.image!;
      await canvas.show(1200, cues);
      expect(canvas.scrolling.first, same(first));
      expect(first.image, same(image));
      expect(first.xPosition, greaterThan(original.first.$3));
      expect(await canvas.pixels(), isNot(equals(pixels)));
      await canvas.show(1900, cues);
      expect(canvas.positions, original);
      expect(await canvas.pixels(), pixels);

      await canvas.show(15000, cues);
      expect(canvas.positions, isEmpty);
      expect(canvas.controller.specialDanmaku, isEmpty);
      expect((await canvas.pixels()).every((b) => b == 0), isTrue);
      canvas.controller.clear();
      await canvas.show(1900, cues);
      expect(canvas.positions, original);
      expect(await canvas.pixels(), pixels);
      final item = canvas.scrolling.first;
      final center = Offset(item.xPosition + item.width / 2, item.height / 2);
      expect(
        canvas.controller.findDanmaku(center).map((hit) => hit.$2),
        contains(item),
      );
      canvas.controller.setMask(
        Path()..addRect(Rect.fromCircle(center: center, radius: 5)),
      );
      expect(canvas.controller.findSingleDanmaku(center), isNull);
      await tester.pump(const Duration(seconds: 1));
      expect(canvas.positions, original);
    },
  );

  testWidgets(
    'wall speed is applied once, fixed velocity includes the trailing width, exact exits',
    (tester) async {
      final canvas = _Canvas(tester);
      await canvas.mount(
        options: const DanmakuOption(
          duration: 2,
          staticDuration: 1,
          fontSize: 10,
          scrollFixedVelocity: true,
        ),
      );
      final list = [
        _cue(0, 'normal'),
        _cue(0, 'reverse', reverse: true),
        _cue(0, 'top', type: DanmakuItemType.top),
      ];
      await canvas.show(1999, list, rate: 2);
      expect(canvas.controller.staticDanmaku.nonNulls, hasLength(1));
      await canvas.show(2000, [], rate: 2, replace: false);
      expect(canvas.controller.staticDanmaku.nonNulls, isEmpty);
      expect(canvas.scrolling, hasLength(2));
      final reverse = canvas.scrolling.last;
      expect(canvas.scrolling.first.xPosition, closeTo(160, 0.001));
      expect(reverse.xPosition, closeTo(160 - reverse.width, 0.001));
      canvas.controller.resume();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(canvas.scrolling.first.xPosition, closeTo(144, 0.001));
      expect(reverse.xPosition, closeTo(176 - reverse.width, 0.001));
      canvas.controller.pause();
      await canvas.show(4100, list, rate: 2);
      expect(canvas.scrolling, hasLength(2));
      expect(canvas.scrolling.first.xPosition, closeTo(-8, 0.001));
      await canvas.show(6100, list, rate: 2);
      expect(canvas.scrolling, isEmpty);
    },
  );

  testWidgets(
    'a historical lane is kept when its predecessor has left the lookback window',
    (tester) async {
      final canvas = _Canvas(tester);
      await canvas.mount();
      final items = [_cue(0, 'lead'), _cue(1, 'follower')];
      await canvas.show(3500, items);
      final lane = canvas.positions.last.$1;
      expect(lane, 1);
      await canvas.show(4000, items.skip(1));
      expect(canvas.positions.single.$1, lane);
      await canvas.show(4001, items);
      expect(canvas.positions, isEmpty);
      await canvas.show(3999, items);
      expect(canvas.scrolling, hasLength(2));
    },
  );

  testWidgets(
    'overflow, hidden types and dense pinned-to-scroll fallback remain stable',
    (tester) async {
      final canvas = _Canvas(tester);
      await canvas.mount(
        size: const Size(200, 40),
        options: const DanmakuOption(
          fontSize: 14,
          hideBottom: true,
          static2Scroll: true,
          massiveMode: true,
        ),
      );
      final list = [
        _cue(100, 'bottom', type: DanmakuItemType.bottom),
        for (var i = 0; i < 32; i++) _cue(100, '$i', type: DanmakuItemType.top),
      ];
      await canvas.show(400, list);
      expect(canvas.positions, hasLength(32));
      final before = canvas.positions;
      await canvas.show(450, list);
      await canvas.show(400, list);
      expect(canvas.positions, before);
      expect(
        canvas.controller.staticDanmaku.nonNulls.single.content.extra,
        '0',
      );
    },
  );
}
