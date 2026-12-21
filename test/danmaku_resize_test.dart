import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _CanvasHarness {
  _CanvasHarness(this.tester, {this.option = const DanmakuOption()});
  final WidgetTester tester;
  final DanmakuOption option;
  late DanmakuController<String> controller;
  int controllersCreated = 0;

  Future<void> size(Size size) => tester.pumpWidget(
    Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: const MediaQueryData(),
        child: Align(
          child: SizedBox.fromSize(
            size: size,
            child: DanmakuScreen<String>(
              createdController: (next) {
                controller = next;
                controllersCreated++;
              },
              option: option,
              size: size,
            ),
          ),
        ),
      ),
    ),
  );

  List<DanmakuItem<String>> get scrolling =>
      controller.scrollDanmaku.expand((track) => track).toList();

  List<DanmakuItem<String>> get fixed =>
      controller.staticDanmaku.nonNulls.toList();

  int scrollLane(DanmakuItem<String> item) =>
      controller.scrollDanmaku.indexWhere((track) => track.contains(item));

  int staticLane(DanmakuItem<String> item) =>
      item.staticTrack ?? controller.staticDanmaku.indexOf(item);
}

double _progress(DanmakuItem<String> item, double width) =>
    (width - item.xPosition) / (width + item.width);

void main() {
  testWidgets('小号弹幕随全屏字号和开关重新排版，保留合并放大比例', (tester) async {
    const option = DanmakuOption(fontSize: 30, strokeWidth: 0);
    final canvas = _CanvasHarness(tester, option: option);
    await canvas.size(const Size(640, 420));
    final controller = canvas.controller;
    controller.addDanmaku(DanmakuContentItem('ABC', isSmall: true));
    controller.addDanmaku(DanmakuContentItem('ABC'));
    controller.addDanmaku(
      DanmakuContentItem(
        'ABC',
        isSmall: true,
        type: DanmakuItemType.top,
        fontScale: 1.5,
      ),
    );
    await tester.pump();
    controller.pause();
    final small = canvas.scrolling.firstWhere((e) => e.content.isSmall);
    final large = canvas.scrolling.firstWhere((e) => !e.content.isSmall);
    final merged = canvas.fixed.single;
    final original = large.width;
    expect(small.width, closeTo(original * 2 / 3, 0.01));
    expect(merged.width, closeTo(original, 0.01));
    controller.updateOption(option.copyWith(smallFontScale: 1));
    await tester.pump();
    expect(small.width, large.width);
    expect(merged.width, closeTo(original * 1.5, 0.01));
    controller.updateOption(option.copyWith(fontSize: 60));
    await tester.pump();
    expect(large.width, closeTo(original * 2, 0.01));
    expect(small.width, closeTo(large.width * 2 / 3, 0.01));
    expect(merged.width, closeTo(large.width, 0.01));
    controller.updateOption(option);
    await tester.pump();
    expect(small.width, closeTo(original * 2 / 3, 0.01));
  });

  testWidgets(
    'entering and leaving fullscreen repositions live scrolling items',
    (tester) async {
      const regular = Size(320, 112);
      const fullscreen = Size(720, 350);
      final canvas = _CanvasHarness(tester);
      await canvas.size(regular);
      final controller = canvas.controller;
      final initialTracks = controller.trackCount;
      for (var i = 0; i < initialTracks; i++) {
        expect(controller.addDanmaku(DanmakuContentItem('消息 $i')), isTrue);
      }
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      controller.pause();
      final live = canvas.scrolling;
      final lastTrackItem = controller.scrollDanmaku.last.single;
      final lastDraw = lastTrackItem.drawTick;
      final progress = _progress(lastTrackItem, regular.width);

      await canvas.size(fullscreen);
      expect(canvas.controllersCreated, 1);
      expect(canvas.scrolling, unorderedEquals(live));
      expect(controller.trackCount, greaterThan(initialTracks));
      expect(canvas.scrollLane(lastTrackItem), controller.trackCount - 1);
      expect(
        _progress(lastTrackItem, fullscreen.width),
        closeTo(progress, 1e-8),
      );
      expect(lastTrackItem.drawTick, lastDraw);
      expect(controller.running, isFalse);

      await canvas.size(regular);
      expect(canvas.scrolling, unorderedEquals(live));
      expect(controller.trackCount, initialTracks);
      expect(canvas.scrollLane(lastTrackItem), initialTracks - 1);
      expect(_progress(lastTrackItem, regular.width), closeTo(progress, 1e-8));
      expect(lastTrackItem.drawTick, lastDraw);
      expect(lastTrackItem.expired, isFalse);
    },
  );

  testWidgets('shrinking keeps live fixed items, then restores edge anchors', (
    tester,
  ) async {
    const regular = Size(300, 75);
    const fullscreen = Size(650, 310);
    final canvas = _CanvasHarness(tester);
    await canvas.size(fullscreen);
    final controller = canvas.controller;
    final originalCount = controller.trackCount;
    for (var i = 0; i < originalCount - 1; i++) {
      expect(
        controller.addDanmaku(
          DanmakuContentItem('顶部 $i', type: DanmakuItemType.top),
        ),
        isTrue,
      );
    }
    expect(
      controller.addDanmaku(
        DanmakuContentItem('底部', type: DanmakuItemType.bottom),
      ),
      isTrue,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    controller.pause();
    final live = canvas.fixed;
    final bottom = live.last;
    final born = bottom.drawTick;

    await canvas.size(regular);
    expect(canvas.fixed, unorderedEquals(live));
    expect(canvas.staticLane(bottom), controller.trackCount - 1);
    expect(
      canvas.fixed.every(
        (item) =>
            item.staticTrack == null ||
            item.staticTrack! < controller.trackCount,
      ),
      isTrue,
    );
    expect(bottom.xPosition, closeTo((regular.width - bottom.width) / 2, 1e-8));
    expect(bottom.drawTick, born);

    await canvas.size(fullscreen);
    expect(canvas.fixed, unorderedEquals(live));
    expect(canvas.fixed.every((item) => item.staticTrack == null), isTrue);
    expect(canvas.staticLane(bottom), controller.trackCount - 1);
    expect(bottom.drawTick, born);

    controller.resume();
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(
      canvas.fixed,
      isEmpty,
      reason: 'rebuilt positions must not restart static lifetimes',
    );
  });

  testWidgets(
    'font change and transient empty layout keep fixed-speed playback state',
    (tester) async {
      final canvas = _CanvasHarness(
        tester,
        option: const DanmakuOption(scrollFixedVelocity: true),
      );
      const regular = Size(330, 112);
      const fullscreen = Size(700, 320);
      await canvas.size(regular);
      final controller = canvas.controller;
      expect(controller.addDanmaku(DanmakuContentItem('测试')), isTrue);
      await tester.pump();
      await tester.pump(const Duration(seconds: 3));
      controller.pause();
      final item = canvas.scrolling.single;
      final progress = _progress(item, regular.width);
      final originalWidth = item.width;
      final drawTick = item.drawTick;

      controller.updateOption(controller.option.copyWith(fontSize: 22));
      await canvas.size(Size.zero);
      await canvas.size(fullscreen);
      expect(canvas.scrolling.single, same(item));
      expect(item.width, greaterThan(originalWidth));
      expect(_progress(item, fullscreen.width), closeTo(progress, 1e-8));
      expect(item.drawTick, drawTick);
      expect(item.expired, isFalse);

      final x = item.xPosition;
      controller.resume();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(
        item.xPosition,
        closeTo(x - fullscreen.width / controller.option.duration, 1e-8),
      );
      expect(item.expired, isFalse);
    },
  );
}
