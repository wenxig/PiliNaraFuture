import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/progress_bar/video_progress_indicator.dart';
import 'package:pilinarafuture/features/downloads/presentation/progress_badge.dart';

void main() {
  late Box<int> positions;
  setUpAll(() async {
    positions = await Hive.openBox<int>('badge', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);

  testWidgets(
    'a write only rebuilds the matching badge, including deletion and grid cell reuse',
    (tester) async {
      await positions.putAll({'1': 5000, '2': 7500});
      Future<void> draw(int first, {int duration = 10000}) => tester.pumpWidget(
        MaterialApp(
          home: Row(
            children: [
              for (final cid in [first, 2])
                SizedBox(
                  width: 170,
                  height: 110,
                  child: Stack(
                    children: [
                      OfflineProgressBadge(
                        store: positions,
                        cid: cid,
                        durationMs: duration,
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      );
      final bars = find.byType(VideoProgressIndicator);
      await draw(1);
      expect(
        tester.widgetList<VideoProgressIndicator>(bars).map((w) => w.progress),
        [.5, .75],
      );
      final other = tester.widget<VideoProgressIndicator>(bars.last);
      await positions.put('1', 12000);
      await tester.pump();
      expect(tester.widget<VideoProgressIndicator>(bars.first).progress, 1);
      expect(tester.widget<VideoProgressIndicator>(bars.last), same(other));
      await draw(3);
      expect(bars, findsOneWidget);
      await positions.put('1', 8000);
      await tester.pump();
      expect(bars, findsOneWidget);
      await positions.put('3', 2500);
      await tester.pump();
      expect(tester.widget<VideoProgressIndicator>(bars.first).progress, .25);
      await positions.delete('3');
      await tester.pump();
      expect(bars, findsOneWidget);
      await draw(3, duration: 0);
      expect(bars, findsNothing);
      await tester.pumpWidget(const SizedBox());
      await positions.put('2', 3000);
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
