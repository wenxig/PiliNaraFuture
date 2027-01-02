import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/people/presentation/space.dart';
import 'package:pilinarafuture/models_new/space/space/data.dart';
import 'package:pilinarafuture/pages/member/actions.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.localCache = await Hive.openBox(
      'localCache',
      bytes: Uint8List(0),
    );
  });
  tearDownAll(Hive.close);

  testWidgets('a profile refresh started before an edit cannot undo it', (
    tester,
  ) async {
    final read = Completer<LoadingState<SpaceData>>();
    final page = MemberController(
      mid: 9,
      vsync: tester,
      load: ({required mid, fromViewAid}) => read.future,
    )..start();
    addTearDown(page.dispose);
    page.acceptRelation(4);
    read.complete(Success(SpaceData(relation: 0)));
    await page.pageRead.pending;
    expect(page.loadingState.peek().isSuccess, isTrue);
    expect(page.relation.peek(), 4);
    expect(page.isFollow, isTrue);
  });

  testWidgets(
    'experience claims are single-shot and tied to the initiating login',
    (tester) async {
      final pending = Completer<LoadingState<void>>();
      final original = activeAccounts.main;
      addTearDown(
        () =>
            activeAccounts.apply({.main: original}, hasLogin: original.isLogin),
      );
      var calls = 0;
      final page = MemberController(
        mid: 9,
        vsync: tester,
        load: ({required mid, fromViewAid}) async => Success(SpaceData()),
        claim: () {
          ++calls;
          return pending.future;
        },
      )..start();
      addTearDown(page.dispose);
      final first = page.claimExperience();
      expect((await page.claimExperience()).isSuccess, isFalse);
      activeAccounts.apply({
        .main: LoginAccount(
          BiliCookieJar.fromJson({'DedeUserID': '17'}),
          null,
          null,
          null,
          'test',
        ),
      }, hasLogin: true);
      pending.complete(const Success(null));
      expect((await first).isSuccess, isFalse);
      expect((await page.claimExperience()).isSuccess, isFalse);
      expect(calls, 1);
    },
  );

  testWidgets(
    'remark editor owns its text through exit and persists only confirmed edits',
    (tester) async {
      final page = MemberController(
        mid: 32,
        vsync: tester,
        load: ({required mid, fromViewAid}) async => Success(SpaceData()),
      )..start();
      addTearDown(page.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => page.editRemark(context),
              child: const Text('edit'),
            ),
          ),
        ),
      );
      Future<void> tap(String title) async {
        await tester.tap(find.text(title));
        await tester.pumpAndSettle();
      }

      await tap('edit');
      await tester.enterText(find.byType(TextFormField), ' ignore ');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(page.remark, isEmpty);
      await tap('edit');
      await tester.enterText(find.byType(TextFormField), ' name\nline two ');
      await tap('确定');
      expect(page.remark, 'name\nline two');
      await tap('edit');
      await tester.enterText(find.byType(TextFormField), '');
      await tap('确定');
      expect(page.remark, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
