import 'dart:ui' as ui;

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:canvas_danmaku/utils/utils.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/design/danmaku_badge.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';

void main() {
  test('thumb uses popularity for color and personal like for fill', () {
    final regular = DanmakuBadge(
      cid: 7,
      account: 1,
      id: 1,
      mid: 'user',
      like: 100,
    );
    final hot = DanmakuBadge(
      cid: 7,
      account: 1,
      id: 2,
      mid: 'user',
      isHot: true,
    );
    const gold = Color(0xffffd700);
    expect(regular.leadingIcon, isNull);
    expect(hot.leadingIcon, (
      icon: CustomIcons.player_dm_tip_like,
      color: gold,
    ));
    regular.setLike(true, 101);
    hot.setLike(true, 1);
    expect(regular.leadingIcon, (
      icon: CustomIcons.player_dm_tip_like_solid,
      color: const Color(0xffffffff),
    ));
    expect(hot.leadingIcon, (
      icon: CustomIcons.player_dm_tip_like_solid,
      color: gold,
    ));
    hot.setLike(false, 0);
    expect(hot.leadingIcon, (
      icon: CustomIcons.player_dm_tip_like,
      color: gold,
    ));
  });

  test('gold thumb is painted before the count and text', () async {
    final font = FontLoader('custom_icon')
      ..addFont(rootBundle.load('assets/fonts/custom_icon.ttf'));
    await font.load();
    final content = DanmakuContentItem(
      'hello',
      color: const Color(0xff0000ff),
      count: 3,
      countPosition: DanmakuCountPosition.head,
      extra: DanmakuBadge(cid: 7, account: 1, id: 1, mid: '', isHot: true),
    );
    final paragraph = DmUtils.generateParagraph(
      content: content,
      fontSize: 24,
      fontWeight: 4,
    );
    final image = DmUtils.recordDanmakuImage(
      contentParagraph: paragraph,
      content: content,
      fontSize: 24,
      fontWeight: 4,
      strokeWidth: 0,
    );
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    var lastGoldX = -1;
    var firstBlueX = image.width;
    for (var y = 0; y < image.height; y++) {
      for (var x = 0; x < image.width; x++) {
        final pixel = (y * image.width + x) * 4;
        if (bytes.getUint8(pixel + 3) < 128) continue;
        if (bytes.getUint8(pixel) > 120 && x > lastGoldX) lastGoldX = x;
        if (bytes.getUint8(pixel + 2) > 120 && x < firstBlueX) firstBlueX = x;
      }
    }
    expect(lastGoldX, greaterThanOrEqualTo(0));
    expect(firstBlueX, lessThan(image.width));
    expect(lastGoldX, lessThan(firstBlueX));
    image.dispose();
    paragraph.dispose();
  });

  testWidgets('paused danmaku gains and loses the prefix width in place', (
    tester,
  ) async {
    late DanmakuController<VideoDanmaku> controller;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: DanmakuScreen<VideoDanmaku>(
            size: const Size(320, 180),
            option: const DanmakuOption(),
            createdController: (value) => controller = value,
          ),
        ),
      ),
    );
    final extra = DanmakuBadge(cid: 7, account: 1, id: 1, mid: '');
    controller.addDanmaku(
      DanmakuContentItem('hello', type: DanmakuItemType.top, extra: extra),
    );
    await tester.pump();
    controller.pause();
    final item = controller.staticDanmaku.nonNulls.single;
    final originalWidth = item.width;
    extra.setLike(true, 1);
    await tester.pump();
    expect(item.width, greaterThan(originalWidth));
    expect(item.content.text, 'hello');
    extra.setLike(false, 0);
    await tester.pump();
    expect(item.width, originalWidth);
  });
}
