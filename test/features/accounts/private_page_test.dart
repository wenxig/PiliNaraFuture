import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/accounts/presentation/private_page.dart';
import 'package:pilinarafuture/i18n/strings.dart';

import '../../fixtures/account.dart';

void main() {
  testWidgets(
    'a switch permanently detaches the old content even within a frame',
    (tester) async {
      final main = activeAccounts.main;
      final video = activeAccounts.video;
      addTearDown(
        () => activeAccounts.apply({
          .main: main,
          .video: video,
        }, hasLogin: main.isLogin),
      );
      await tester.pumpWidget(
        const MaterialApp(home: PrivatePage(child: Text('private'))),
      );
      expect(find.text('private'), findsOneWidget);
      activeAccounts.apply({
        .video: fixtureAccount(23),
      }, hasLogin: main.isLogin);
      await tester.pump();
      expect(find.text('private'), findsOneWidget);
      activeAccounts
        ..apply({.main: fixtureAccount()}, hasLogin: true)
        ..apply({.main: main}, hasLogin: main.isLogin);
      await tester.pump();
      expect(find.text('private'), findsNothing);
      expect(find.text(tr('account.viewExpired')), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
