import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/accounts/presentation/switcher.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

void main() {
  for (final reduced in [true, false]) {
    testWidgets('账号草稿在取消、确认和新增时只返回一种结果 reduced=$reduced', (tester) async {
      final guest = AnonymousAccount();
      final user = LoginAccount(
        BiliCookieJar.fromJson({'DedeUserID': '14'}),
        null,
        null,
        null,
        'test',
      );
      final roles = List<Account>.filled(AccountType.values.length, guest);
      final choices = <AccountChoice?>[];
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () async => choices.add(
                  await showDialog<AccountChoice>(
                    context: context,
                    builder: (_) => AccountSwitcher(
                      current: roles,
                      options: {guest: '0', user: '14'},
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      Future<void> tap(Finder finder) async {
        await tester.tap(finder);
        await tester.pumpAndSettle();
      }

      await tap(find.text('open'));
      await tap(find.text('14'));
      await tap(find.text('取消'));
      expect(choices, [null]);
      await tap(find.text('open'));
      await tap(find.text('详细'));
      await tap(find.text('14').first);
      await tap(find.text('确定'));
      expect((choices.last! as RolesChosen).changes, {AccountType.main: user});
      await tap(find.text('open'));
      await tap(find.text('14'));
      await tap(find.text('确定'));
      expect((choices.last! as RolesChosen).changes, {
        for (final role in AccountType.values) role: user,
      });
      expect(roles, everyElement(same(guest)));
      await tap(find.text('open'));
      await tap(find.byIcon(Icons.login_outlined));
      expect(choices.last, isA<LoginRequested>());
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('账号切换在小屏双倍字号下仍能访问所有角色', (tester) async {
    tester.view.physicalSize = const Size(320, 540);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final guest = AnonymousAccount();
    final user = LoginAccount(
      BiliCookieJar.fromJson({'DedeUserID': '3091234578745231'}),
      null,
      null,
      null,
      'test',
    );
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: Scaffold(
          body: AccountSwitcher(
            current: [user, guest, guest, user],
            options: {guest: '0', user: user.storageKey},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text(user.storageKey),
      findsNWidgets(AccountType.values.length),
    );
    await tester.ensureVisible(find.text(user.storageKey).last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
