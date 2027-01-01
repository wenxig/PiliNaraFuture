import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/author_speed.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/author_play_speed.dart';
import 'package:pilinarafuture/pages/setting/pages/play_speed_set.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/speeds.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadChineseStrings();
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.video = await Hive.openBox('video', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  setUp(() async {
    await localBoxes.video.clear();
    await localBoxes.setting.clear();
  });

  testWidgets(
    'quick editor recognizes concurrent changes and distinguishes removal from cancel',
    (tester) async {
      const original = AuthorPlaySpeed(mid: 42, name: 'A', speed: 2);
      await prefs.write(K.authorPlaySpeeds.to({42: original}));
      AuthorSpeedResult? result;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Material(
              child: TextButton(
                onPressed: () async {
                  result = await showAuthorSpeed(
                    context,
                    mid: 42,
                    name: 'A',
                    title: 'choose',
                    quick: true,
                  );
                },
                child: const Text('edit'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1.5'));
      await tester.pump();
      await prefs.editAuthor(
        42,
        expected: original,
        next: original.copyWith(speed: 3),
      );
      await tester.tap(
        find.text(tr('pages.video.widgets.header_control.text_a7ec01a6')),
      );
      await tester.pumpAndSettle();
      expect(find.text(tr('speed.stale')), findsOneWidget);
      expect(prefs.playSpeedForAuthor(42), 3);
      expect(result, isNull);
      expect(
        tester
            .widget<ChoiceChip>(find.widgetWithText(ChoiceChip, '3.0'))
            .selected,
        isTrue,
      );
      await tester.tap(
        find.text(tr('pages.video.widgets.header_control.text_b7cccb29')),
      );
      await tester.pumpAndSettle();
      expect(result, (speed: null));
      expect(prefs.authorPlaySpeeds, isEmpty);
      await tester.tap(find.text('edit'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(tr('pages.setting.pages.play_speed_set.text_2cd0f3be')),
      );
      await tester.pumpAndSettle();
      expect(result, isNull);
    },
  );

  testWidgets(
    'open settings reflect preset, lock and author updates on a narrow phone',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(324, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.45)),
              child: const PlaySpeedPage(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final longPress = find.text(
        tr('pages.setting.pages.play_speed_set.text_de112f61'),
      );
      expect(longPress, findsOneWidget);
      await prefs.write(K.enableAutoLongPressSpeed.to(true));
      await prefs.editSpeed(.add, 1.3);
      await tester.pumpAndSettle();
      expect(longPress, findsNothing);
      expect(find.text('1.3'), findsOneWidget);
      await tester.ensureVisible(find.text('1.3'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('1.3'));
      await tester.pumpAndSettle();
      final title = tr('pages.setting.pages.play_speed_set.title_94f9acbe');
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
      expect(prefs.defaultSpeed, 1.3);
      await prefs.editAuthor(
        42,
        expected: null,
        next: const AuthorPlaySpeed(mid: 42, name: 'A', speed: 2),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('A'),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('2.0x'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.delete_outline));
      await tester.pumpAndSettle();
      expect(prefs.authorPlaySpeeds, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'invalid or duplicate speeds stay editable and a valid entry closes the dialog',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: PlaySpeedPage()));
      await tester.pumpAndSettle();
      final add = find
          .text(tr('pages.setting.pages.play_speed_set.text_7a8a11ea'))
          .first;
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      Future<void> enter(String text) async {
        await tester.enterText(find.byType(TextFormField), text);
        await tester.tap(
          find.text(tr('pages.setting.pages.play_speed_set.text_36f33ada')),
        );
        await tester.pumpAndSettle();
      }

      await enter('0');
      expect(find.text(tr('speed.invalid')), findsOneWidget);
      await enter('1');
      expect(
        find.text(tr('pages.setting.pages.play_speed_set.showtoast_ea200353')),
        findsOneWidget,
      );
      await enter('1.35');
      expect(find.byType(TextFormField), findsNothing);
      expect(prefs.speedList, contains(1.35));
    },
  );
}
