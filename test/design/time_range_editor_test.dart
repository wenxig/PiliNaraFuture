import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/time_range_editor.dart';
import 'package:pilinarafuture/domain/media_range.dart';

void main() {
  test(
    'clock fields preserve milliseconds through minute and hour carries',
    () {
      expect(MediaBounds.label(0), '00:00');
      expect(MediaBounds.label(59.9998), '01:00.000');
      expect(MediaBounds.label(3599.9999), '01:00:00.000');
      for (final ms in [0, 1, 1000, 12345, 60000, 3600001, 360000003]) {
        final seconds = ms / 1000;
        expect(
          MediaBounds.parseTime(MediaBounds.label(seconds), duration: seconds),
          closeTo(seconds, .00001),
        );
      }
      for (final invalid in [
        '',
        '..',
        '13.5',
        '2:',
        '-1',
        'NaN',
        'Infinity',
        '1::2',
      ]) {
        expect(
          MediaBounds.parseTime(invalid, duration: 12),
          isNull,
          reason: invalid,
        );
      }
    },
  );

  for (final point in [false, true]) {
    testWidgets(
      'enter only closes the editor and changing a marker keeps its two ends together point=$point',
      (tester) async {
        tester.view.physicalSize = const Size(320, 530);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        MediaRange value = (start: 0, end: point ? 0 : 100);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.7)),
              child: child!,
            ),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, rebuild) => TimeRangeEditor(
                  value: value,
                  duration: 120,
                  point: point,
                  currentPosition: () => 6.75,
                  onChanged: (changed) => rebuild(() => value = changed),
                ),
              ),
            ),
          ),
        );
        expect(find.byIcon(Icons.edit), findsNWidgets(point ? 1 : 2));
        await tester.tap(find.byIcon(Icons.edit).first);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextFormField), '01:10.333');
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        expect(value.start, closeTo(70.333, .00001));
        expect(value.end, closeTo(point ? 70.333 : 100, .00001));
        expect(find.byType(TextFormField), findsNothing);
        await tester.tap(find.byIcon(Icons.my_location).first);
        await tester.pumpAndSettle();
        expect(value.start, 6.75);
        expect(value.end, point ? 6.75 : 100);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
