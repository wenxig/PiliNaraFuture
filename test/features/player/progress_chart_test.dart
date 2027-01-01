import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/progress_chart.dart';

void main() {
  testWidgets(
    'only new trend data or colour replace the chart, geometry stays independent',
    (t) async {
      final samples = <double>[1, 3, 7, 5];
      Future<void> draw(
        List<double> data, {
        bool chapters = false,
        bool fixed = false,
        Color color = Colors.red,
      }) => t.pumpWidget(
        MaterialApp(
          home: Center(
            child: SizedBox(
              width: 330,
              child: ProgressChart(
                hasChapters: chapters,
                fixedLayoutHeight: fixed,
                color: color,
                trend: data,
              ),
            ),
          ),
        ),
      );
      LineChart chart() => t.widget<LineChart>(find.byType(LineChart));
      await draw(samples);
      final first = chart();
      final h = t.getSize(find.byType(ProgressChart)).height;
      expect(first.duration, Duration.zero);
      await draw(samples, chapters: true);
      expect(chart(), same(first));
      expect(t.getSize(find.byType(ProgressChart)).height, h + 15);
      await draw(samples, fixed: true);
      expect(chart(), same(first));
      expect(t.getSize(find.byType(ProgressChart)).height, 12);
      await draw(samples, color: Colors.green, fixed: true);
      expect(chart(), isNot(same(first)));
      expect(chart().data.lineBarsData.single.color, Colors.green);
      await draw([8]);
      expect(chart().data.maxY, 8);
      await draw([double.nan]);
      expect(find.byType(LineChart), findsNothing);
      await draw([]);
      expect(find.byType(LineChart), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}
