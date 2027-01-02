import 'dart:ui' as ui;

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/danmaku_msg.dart';
import 'package:pilinarafuture/models_new/live/live_danmaku/live_emote.dart';

class _Frames extends ImageStreamCompleter {
  bool get listening => hasListeners;
  void emit(Color color) {
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawColor(color, BlendMode.src);
    final picture = recorder.endRecording();
    setImage(ImageInfo(image: picture.toImageSync(2, 2)));
    picture.dispose();
  }
}

class _Provider extends ImageProvider<_Provider> {
  final frames = _Frames();
  @override
  Future<_Provider> obtainKey(ImageConfiguration configuration) async => this;
  @override
  void resolveStreamForKey(
    ImageConfiguration configuration,
    ImageStream stream,
    _Provider key,
    ImageErrorListener handleError,
  ) => stream.setCompleter(frames);
}

void main() {
  test(
    'prefetched messages preserve report fields without global settings',
    () {
      final message = DanmakuMsg.fromPrefetch({
        'user': {
          'base': {'name': 'A'},
          'uid': 8,
        },
        'text': 'test',
        'id_str': '10000000000000001',
        'dm_type': 1,
        'check_info': {'ts': 2, 'ct': 'v'},
        'medal': 'disabled',
      }, showMedal: false);
      expect(message.medalInfo, isNull);
      expect(message.extra.toJson(), {
        'id': '10000000000000001',
        'mid': 8,
        'dm_type': 1,
        'ts': 2,
        'ct': 'v',
      });
    },
  );

  test('混排保留原文、重复表情与未知标识', () {
    final message = DanmakuMsg(
      name: 'A',
      text: '👍[大笑]好[大笑][未知]',
      extra: const LiveDanmaku(id: 1, mid: 1, dmType: 0, ts: 1, ct: 1),
      emots: BaseEmote.parseMap({
        '[大笑]': {'url': '//i0.hdslb.com/a.gif'},
        '[未知]': <String, dynamic>{},
        '': <String, dynamic>{},
      }),
    );
    expect(message.images.map((p) => p.start), [2, 7]);
    expect(message.images.first.image.url, 'https://i0.hdslb.com/a.gif');
    expect(message.text, '👍[大笑]好[大笑][未知]');
  });

  testWidgets('动态装扮高两行且允许相邻轨道重叠，换帧复用文字缓存，清屏解除监听', (tester) async {
    late DanmakuController<String> controller;
    const size = Size(400, 360);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(),
          child: Center(
            child: SizedBox.fromSize(
              size: size,
              child: DanmakuScreen<String>(
                createdController: (c) => controller = c,
                option: const DanmakuOption(
                  fontSize: 20,
                  lineHeight: 1.5,
                  strokeWidth: 0,
                ),
                size: size,
              ),
            ),
          ),
        ),
      ),
    );
    final provider = _Provider();
    final sticker = DanmakuContentItem<String>(
      '[装扮]',
      rows: 2,
      images: [(start: 0, end: 4, aspectRatio: 1.5, provider: provider)],
    );
    expect(controller.addDanmaku(sticker), isTrue);
    controller.addDanmaku(DanmakuContentItem('文字'));
    controller.addDanmaku(
      DanmakuContentItem(
        '[装扮]',
        type: DanmakuItemType.bottom,
        rows: 2,
        images: sticker.images,
      ),
    );
    controller.addDanmaku(
      DanmakuContentItem('底部', type: DanmakuItemType.bottom),
    );
    await tester.pump();
    expect(controller.scrollDanmaku[1].single.content.text, '文字');
    expect(
      controller.staticDanmaku[controller.trackCount - 2]?.content.text,
      '底部',
    );
    final item = controller.scrollDanmaku[0].single;
    expect(item.width, closeTo(90, .1));
    expect(item.height, closeTo(60, .1));
    expect(item.paintTop(330, 360), 300);
    expect(item.paintTop(60, 360), 60);
    final raster = item.image;
    for (final color in [const Color(0xffff0000), const Color(0xff00ff00)]) {
      provider.frames.emit(color);
      await tester.pump(const Duration(milliseconds: 100));
      expect(item.image, same(raster));
      final recorder = ui.PictureRecorder();
      item.paintImages(Canvas(recorder), Offset.zero);
      final picture = recorder.endRecording();
      final pixel = await tester.runAsync(() async {
        final image = await picture.toImage(90, 60);
        final data = await image.toByteData();
        image.dispose();
        return data!.getUint32((30 * 90 + 45) * 4);
      });
      picture.dispose();
      expect(pixel, (color.toARGB32() << 8 & 0xffffffff) | 255);
    }
    controller.updateOption(controller.option.copyWith(area: .09));
    await tester.pump();
    expect(controller.trackCount, 1);
    expect(item.height, closeTo(60, .1));
    expect(provider.frames.listening, isTrue);
    controller.clear();
    expect(provider.frames.listening, isFalse);
  });
}
