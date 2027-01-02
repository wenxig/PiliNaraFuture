import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/data/cookie_login.dart';
import 'package:pilinarafuture/pages/login/controller.dart';
import 'package:pilinarafuture/pages/login/view.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.localCache = await Hive.openBox(
      'localCache',
      bytes: Uint8List(0),
    );
  });
  tearDownAll(Hive.close);

  testWidgets(
    'only a current submission can save, and leaving during a write cannot pop a different page',
    (tester) async {
      final checks = <Completer<LoadingState<void>>>[];
      final writes = <int>[];
      final writing = Completer<void>();
      final form = LoginPageController(
        vsync: tester,
        captcha: (_) async => fail('unexpected captcha'),
        checkPhone: (_, _, _) async => fail('unexpected phone request'),
        chooseRoles: () async => fail('obsolete login'),
        onLoggedIn: () => fail('obsolete navigation'),
        cookies: CookieLogin(
          check: (_) {
            final check = Completer<LoadingState<void>>();
            checks.add(check);
            return check.future;
          },
        ),
        save: (account) {
          writes.add(account.mid);
          return writing.future;
        },
      )..start();
      form.tabController.index = 3;
      final text = form.cookieTextController;
      const source = 'DedeUserID=81; bili_jct=test; SESSDATA=fixture';
      text.text = source;
      final old = form.loginByCookie();
      await form.loginByCookie();
      expect(checks, hasLength(1));
      text
        ..text = ''
        ..text = source;
      final other = form.loginByCookie();
      checks[0].complete(const Success(null));
      await old;
      expect(form.busy, isTrue);
      form.tabController.index = 1;
      form.tabController.index = 3;
      checks[1].complete(const Success(null));
      await other;
      expect(writes, isEmpty);
      final current = form.loginByCookie();
      checks.last.complete(const Success(null));
      await tester.pump();
      expect(writes, [81]);
      await form.loginByCookie();
      expect(checks, hasLength(3));
      form.dispose();
      writing.complete();
      await current;
      expect(tester.takeException(), isNull);
    },
  );

  for (final reduced in [true, false]) {
    testWidgets(
      'password and SMS forms retain drafts while changing tabs and orientation reduced=$reduced',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(390, 830);
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: child!,
            ),
            home: const LoginPage(),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(Tab), findsNWidgets(4));
        await tester.enterText(find.byType(TextField).first, 'draft');
        await tester.tap(find.byIcon(Icons.sms_outlined));
        await tester.pumpAndSettle();
        expect(find.byIcon(Icons.send), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, '12345');
        tester.view.physicalSize = const Size(830, 390);
        await tester.pumpAndSettle();
        expect(find.text('12345'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.password));
        await tester.pumpAndSettle();
        expect(find.text('draft'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  }
}
