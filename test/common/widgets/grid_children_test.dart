import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image_grid/image_grid_builder.dart';
import 'package:pilinarafuture/common/widgets/image_grid/image_grid_view.dart';
import 'package:pilinarafuture/pages/member_opus/widgets/opus_grid.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);

  testWidgets(
    'thumbnail gestures, secondary button and keyboard address the right cell',
    (tester) async {
      final taps = <int>[];
      final menu = <(int, Offset)>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 310,
                child: ImageGridBuilder(
                  itemCount: 6,
                  itemKey: ValueKey<int>.new,
                  label: (index) => 'photo $index',
                  itemBuilder: (_, _, _) =>
                      const ColoredBox(color: Colors.blue),
                  onTap: taps.add,
                  onLongPressStart: (i, offset) => menu.add((i, offset)),
                  onSecondaryTapUp: (i, offset) => menu.add((i, offset)),
                ),
              ),
            ),
          ),
        ),
      );
      Finder tile(int i) => find.byKey(ValueKey(i));
      final a = tester.getCenter(tile(0)), b = tester.getCenter(tile(1));
      expect(b - a, const Offset(105, 0));
      expect(tester.getCenter(tile(4)) - a, const Offset(105, 105));
      final finger = await tester.startGesture(a, pointer: 10);
      final second = await tester.startGesture(b, pointer: 11);
      await second.cancel();
      await finger.up();
      await tester.pumpAndSettle();
      expect(taps, [0]);
      final down = await tester.startGesture(b, pointer: 12);
      await tester.tapAt(a + const Offset(52, 0), pointer: 13);
      await down.up();
      await tester.pumpAndSettle();
      expect(taps, [0, 1]);
      final drag = await tester.startGesture(a);
      await drag.moveTo(b);
      await drag.up();
      expect(taps, [0, 1]);
      await tester.longPressAt(b);
      final mouse = await tester.startGesture(
        a,
        kind: PointerDeviceKind.mouse,
        buttons: kSecondaryMouseButton,
      );
      await mouse.up();
      await tester.pumpAndSettle();
      expect(menu, [(1, b), (0, a)]);
      expect(taps, [0, 1]);
      expect(find.bySemanticsLabel('photo 0'), findsOneWidget);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(taps, [0, 1, 0]);
    },
  );

  testWidgets(
    'grid limits the tallest and smallest inputs, retains four-photo sizing and mirrors positions',
    (tester) async {
      Future<void> pump(
        int count, {
        Size? single,
        double width = 310,
        bool rtl = false,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Directionality(
                textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: width,
                    child: ImageGridBuilder(
                      itemCount: count,
                      singleImage: single,
                      itemKey: ValueKey<int>.new,
                      itemBuilder: (_, _, _) => const SizedBox(),
                      onTap: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      Finder tile(int i) => find.byKey(ValueKey(i));
      await pump(1, single: const Size(1000, 500));
      expect(tester.getSize(tile(0)), const Size(310, 155));
      await pump(1, single: const Size(120, 2000));
      expect(tester.getSize(tile(0)), const Size(120, 312));
      await pump(2);
      expect(tester.getSize(tile(0)), const Size.square(152.5));
      await pump(4);
      expect(tester.getSize(tile(0)), const Size.square(100));
      expect(
        tester.getTopLeft(tile(3)) - tester.getTopLeft(tile(0)),
        const Offset(105, 105),
      );
      await pump(4, rtl: true);
      expect(
        tester.getTopLeft(tile(3)) - tester.getTopLeft(tile(0)),
        const Offset(-105, 105),
      );
      await pump(9, width: 4);
      expect(tester.getSize(tile(0)).width, greaterThan(0));
      await pump(0);
      expect(tile(0), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'repeated sources retain distinct hero identities per post and position',
    (tester) async {
      final invalid = ImageModel(width: double.infinity, height: -20, url: '');
      expect((invalid.width, invalid.height), (1, 1));
      Future<void> pump() async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Column(
                children: [
                  for (var i = 0; i < 2; i++)
                    SizedBox(
                      width: 210,
                      child: ImageGridView(picArr: [invalid, invalid]),
                    ),
                ],
              ),
            ),
          ),
        );
      }

      List<Object> identities() => tester
          .widgetList<Hero>(find.byType(Hero))
          .map((hero) => hero.tag)
          .toList();
      await pump();
      final tags = identities();
      expect(tags.toSet(), hasLength(4));
      await pump();
      expect(identities(), tags);
      expect(tester.takeException(), isNull);
    },
  );

  for (final opus in [false, true]) {
    testWidgets('${opus ? 'Opus' : 'Image'} grid preserves keyed children', (
      tester,
    ) async {
      Future<void> pump(List<String> ids) async {
        final children = [
          for (final (i, id) in ids.indexed)
            LayoutId(key: ValueKey(id), id: i, child: const SizedBox()),
        ];
        await tester.pumpWidget(
          opus
              ? OpusGridBuilder(
                  gridDelegate: const OpusGridDelegate(
                    maxCrossAxisExtent: 200,
                    childAspectRatio: 1,
                  ),
                  builder: (_, _) => children,
                )
              : ImageGridBuilder(
                  itemCount: ids.length,
                  itemKey: (index) => ValueKey(ids[index]),
                  onTap: (_) {},
                  itemBuilder: (_, _, _) => const SizedBox(),
                ),
        );
      }

      await pump(['a', 'b']);
      final kept = find.byKey(const ValueKey('b'));
      final original = tester.element(kept);
      final before = tester.getTopLeft(kept);
      await pump(['b', 'c', 'd']);
      expect(tester.element(kept), same(original));
      expect(tester.getTopLeft(kept).dx, lessThan(before.dx));
      expect(find.byKey(const ValueKey('a')), findsNothing);
      expect(find.byKey(const ValueKey('d')), findsOneWidget);
    });
  }
}
