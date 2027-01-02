import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/coins.dart';
import 'package:pilinarafuture/features/video/presentation/coins.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });

  Future<BuildContext> mount(
    WidgetTester tester,
    ValueNotifier<bool> reduced, {
    bool wide = false,
  }) async {
    tester.view.physicalSize = wide
        ? const Size(720, 350)
        : const Size(320, 530);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(reduced.dispose);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => ValueListenableBuilder<bool>(
          valueListenable: reduced,
          builder: (context, flag, _) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.7),
              disableAnimations: flag,
            ),
            child: child!,
          ),
        ),
        home: const Scaffold(body: Text('article')),
      ),
    );
    return tester.element(find.byType(Scaffold));
  }

  Future<CoinChoice?> show(BuildContext page, {bool like = false}) =>
      chooseCoins(
        page,
        CoinOffer(given: 0, available: 4, hasCopyright: true, allowLike: like),
        experience: () async => const Success(5),
      );

  for (final reduced in [false, true]) {
    testWidgets(
      'a cancelled upward drag returns nothing and a double tap confirms once, reduced=$reduced',
      (tester) async {
        final page = await mount(tester, ValueNotifier(reduced));
        final results = <CoinChoice?>[];
        show(page).then(results.add);
        await tester.pumpAndSettle();
        final button = find.bySemanticsLabel(tr('coins.giveOne'));
        expect(button, findsOneWidget);
        final start = tester.getCenter(button);
        final drag = await tester.startGesture(start);
        await drag.moveBy(const Offset(0, -38));
        await drag.moveBy(const Offset(0, -45));
        await drag.cancel();
        await tester.pumpAndSettle();
        expect(results, isEmpty);
        await tester.tap(button);
        await tester.tapAt(start);
        await tester.pump();
        if (!reduced) expect(results, isEmpty);
        await tester.pumpAndSettle();
        expect(results, [(count: 1, like: false)]);
        expect(find.text('article'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
  testWidgets('an external back action cancels a payment in flight', (
    tester,
  ) async {
    final page = await mount(tester, ValueNotifier(false));
    final result = show(page, like: true);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(tr('coins.giveOne')));
    await tester.pump(const Duration(milliseconds: 90));
    Navigator.pop(page);
    await tester.pumpAndSettle();
    expect(await result, isNull);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'a system motion change settles the selected two-coin choice in a short landscape window',
    (tester) async {
      final reduced = ValueNotifier(false);
      final page = await mount(tester, reduced, wide: true);
      final result = show(page);
      await tester.pumpAndSettle();
      await tester.drag(
        find.bySemanticsLabel(tr('coins.giveOne')),
        const Offset(-85, 0),
      );
      await tester.pumpAndSettle();
      final selected = find.bySemanticsLabel(tr('coins.giveTwo'));
      expect(selected, findsOneWidget);
      await tester.tap(selected);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      reduced.value = true;
      await tester.pumpAndSettle();
      expect(await result, (count: 2, like: false));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'a newer dialog stays open and the interrupted confirmation can be tried again',
    (tester) async {
      final page = await mount(tester, ValueNotifier(false));
      final result = show(page);
      await tester.pumpAndSettle();
      final pay = find.bySemanticsLabel(tr('coins.giveOne'));
      await tester.tap(pay);
      await tester.pump(const Duration(milliseconds: 40));
      if (!page.mounted) fail('page was removed before the dialog');
      showDialog<void>(
        context: page,
        builder: (_) => const AlertDialog(title: Text('new')),
      );
      await tester.pumpAndSettle();
      expect(find.text('new'), findsOneWidget);
      if (page.mounted) Navigator.pop(page);
      await tester.pumpAndSettle();
      await tester.tap(pay);
      await tester.pumpAndSettle();
      expect(await result, (count: 1, like: false));
    },
  );
}
