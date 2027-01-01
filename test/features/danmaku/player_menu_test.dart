import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/danmaku/presentation/entrance.dart';
import 'package:pilinarafuture/features/danmaku/presentation/player_menu.dart';

void main() {
  test('timestamps are bounded by the playing video and reject overflow', () {
    expect(
      danmakuTimestamp('进度：1：02：03', 4000000),
      const Duration(hours: 1, minutes: 2, seconds: 3),
    );
    expect(danmakuTimestamp('00:02', 2000), isNull);
    expect(danmakuTimestamp('第 00:02 秒', 2001), const Duration(seconds: 2));
    expect(danmakuTimestamp('0:00', 1000), isNull);
    expect(danmakuTimestamp('0:12', null), isNull);
    expect(
      danmakuTimestamp('999999999999999999999999999999:12', 40000),
      isNull,
    );
    expect(danmakuTimestamp('9999999:999999999:12', 40000), isNull);
    expect(danmakuTimestamp('1:90', 40000), isNull);
  });

  test(
    'narrow players keep buttons inside the edge or drop a detached cue',
    () {
      for (final seek in [false, true]) {
        final count = seek ? 4 : 3;
        for (final width in [0.0, 40.0, 101.0, 115.0, 160.0, 250.0, 640.0]) {
          for (final x in [0.0, width / 2, width]) {
            final placement = danmakuMenuAnchor(
              playerWidth: width,
              x: x,
              itemX: 0,
              canSeek: seek,
            );
            if (width < count * 24 + 10) {
              expect(placement, isNull);
              continue;
            }
            final (:buttonWidth, :right, :tip) = placement!;
            expect(buttonWidth, inInclusiveRange(24, 40));
            expect(right, greaterThanOrEqualTo(5));
            expect(
              width - right - buttonWidth * count,
              greaterThanOrEqualTo(4.999),
            );
            expect(tip, inInclusiveRange(0, buttonWidth * count));
          }
        }
      }
      expect(
        danmakuMenuAnchor(playerWidth: 350, x: 0, itemX: 300, canSeek: false),
        isNull,
      );
      expect(
        danmakuMenuAnchor(
          playerWidth: 350,
          x: double.nan,
          itemX: 0,
          canSeek: true,
        ),
        isNull,
      );
    },
  );

  testWidgets('a live timestamp never seeks, a matching video timestamp does', (
    tester,
  ) async {
    final seeks = <Duration>[];
    var closed = 0;
    Future<void> draw(DanmakuExtra extra, {int? roomId}) async {
      final item = DanmakuItem<DanmakuExtra>(
        content: DanmakuContentItem('01:23', extra: extra),
        height: 20,
        width: 50,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 135,
              height: 96,
              child: Builder(
                builder: (context) => DanmakuMenuLayer(
                  menu: danmakuMenu(
                    context,
                    item: item,
                    position: const Offset(70, 0),
                    playerWidth: 135,
                    roomId: roomId,
                    durationMs: 120000,
                    seek: (target) async => seeks.add(target),
                    close: () => closed++,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    const live = LiveDanmaku(id: 1, mid: 2, dmType: 1, ts: 0, ct: 1);
    await draw(live, roomId: 7);
    expect(find.byType(PressTarget), findsNWidgets(3));
    expect(find.byIcon(Icons.gps_fixed_outlined), findsNothing);
    await draw(live);
    expect(find.byType(PressTarget), findsNothing);
    await draw(VideoDanmaku(id: 1, cid: 1, account: 0, mid: 'user'));
    expect(find.byType(PressTarget), findsNWidgets(4));
    await tester.tap(find.byIcon(Icons.gps_fixed_outlined));
    await tester.pumpAndSettle();
    expect(seeks, [const Duration(seconds: 83)]);
    expect(closed, 1);
    expect(tester.takeException(), isNull);
  });
}
