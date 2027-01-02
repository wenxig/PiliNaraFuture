import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:pilinarafuture/design/icons.dart';
import 'package:pilinarafuture/features/player/presentation/chapter_button.dart';
import 'package:pilinarafuture/features/player/presentation/choice_menu.dart';
import 'package:pilinarafuture/features/player/presentation/progress_track.dart';
import 'package:pilinarafuture/state/signals.dart';

class _Markers extends Fake implements ProgressMarkers {
  @override
  final viewPointList = ListSignal(<ViewPointSegment>[
    const ViewPointSegment(end: .4, from: 0, to: 10, title: 'intro'),
    const ViewPointSegment(
      end: 1,
      from: 10,
      to: 25,
      title: '长标题 🧑‍🚀 需要整体省略，不能截断多码点字符',
    ),
  ]);
  @override
  final showVP = signal(true);
}

void main() {
  testWidgets(
    'the chapter is stable across ticks, scales and follows a new source',
    (tester) async {
      var position = signal(0);
      final chapters = _Markers();
      var taps = 0;
      Future<void> draw() => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.7)),
              child: Center(
                child: ChapterButton(
                  markers: chapters,
                  position: position,
                  wide: false,
                  width: 35,
                  onTap: () => taps++,
                ),
              ),
            ),
          ),
        ),
      );
      await draw();
      final title = tester.widget<Text>(find.text('intro'));
      position.value = 7;
      await tester.pump();
      expect(tester.widget<Text>(find.text('intro')), same(title));
      position.value = 10;
      await tester.pump();
      final long = find.textContaining('长标题');
      expect(long, findsOneWidget);
      expect(tester.widget<Text>(long).overflow, TextOverflow.ellipsis);
      expect(
        tester.getSize(find.byType(ChapterButton)).width,
        lessThanOrEqualTo(135),
      );
      await tester.tap(long);
      await tester.pumpAndSettle();
      expect(taps, 1);
      position = signal(0);
      await draw();
      expect(find.text('intro'), findsOneWidget);
      position.value = 26;
      await tester.pump();
      expect(find.byIcon(CustomIcons.view_headline_rotate_90), findsOneWidget);
      chapters.viewPointList.clear();
      await tester.pump();
      expect(find.byIcon(CustomIcons.view_headline_rotate_90), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'a menu captures the source on opening and ignores late choices',
    (tester) async {
      var revision = 0;
      final selected = <int>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: PlayerChoiceMenu<int>(
                tooltip: 'quality',
                selected: 80,
                options: () => [16, 80, 120],
                label: (value) => 'choice $value',
                enabled: (value) => value != 120,
                guard: () {
                  final initial = revision;
                  return () => revision == initial;
                },
                choose: selected.add,
              ),
            ),
          ),
        ),
      );
      Future<void> open() async {
        await tester.tap(find.text('choice 80'));
        await tester.pumpAndSettle();
        expect(find.text('choice 16'), findsOneWidget);
      }

      await open();
      revision++;
      await tester.tap(find.text('choice 16'));
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      await open();
      await tester.tap(find.text('choice 120'));
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      await tester.tap(find.text('choice 16'));
      await tester.pumpAndSettle();
      expect(selected, [16]);
    },
  );
}
