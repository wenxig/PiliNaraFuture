import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/features/people/data/author_lookup.dart';
import 'package:pilinarafuture/features/people/presentation/author_picker.dart';
import 'package:pilinarafuture/i18n/strings.dart';

class _Lookup implements AuthorLookup {
  final suggestions = Completer<List<AuthorChoice>?>();
  final card = Completer<String?>();
  late CancelToken token;
  @override
  Future<List<AuthorChoice>?> search(String keyword, CancelToken token) {
    this.token = token;
    return suggestions.future;
  }

  @override
  Future<String?> name(int mid) => card.future;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadChineseStrings);
  late ValueNotifier<int> accounts;
  late _Lookup lookup;
  AuthorChoice? result;

  Future<void> open(WidgetTester tester) async {
    accounts = ValueNotifier(0);
    addTearDown(accounts.dispose);
    lookup = _Lookup();
    result = null;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Material(
            child: TextButton(
              onPressed: () async {
                result = await showAppDialog<AuthorChoice>(
                  context: context,
                  builder: (_) =>
                      AuthorPicker(lookup: lookup, accounts: accounts),
                );
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  Future<void> search(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).first, 'somebody');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
  }

  testWidgets(
    'a new UID takes ownership and an unavailable card preserves UID fallback',
    (tester) async {
      await open(tester);
      await search(tester);
      await tester.enterText(find.byType(TextField).last, '123');
      expect(lookup.token.isCancelled, isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      lookup.suggestions.complete([(mid: 1, name: 'stale')]);
      await tester.pump();
      expect(find.text('stale'), findsNothing);
      lookup.card.completeError(StateError('unavailable'));
      await tester.pumpAndSettle();
      expect(result, (mid: 123, name: 'UID:123'));
    },
  );

  testWidgets(
    'account changes revoke pending lookup even if the account switches back',
    (tester) async {
      await open(tester);
      await search(tester);
      accounts.value++;
      accounts.value--;
      expect(lookup.token.isCancelled, isTrue);
      lookup.suggestions.complete([(mid: 3, name: 'old')]);
      await tester.pumpAndSettle();
      expect(find.text('old'), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      await tester.enterText(find.byType(TextField).last, '10');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.enterText(find.byType(TextField).last, '11');
      lookup.card.complete('stale');
      await tester.pumpAndSettle();
      expect(find.byType(AuthorPicker), findsOneWidget);
      expect(result, isNull);
    },
  );

  testWidgets('results fit a short screen and can be selected after search', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(340, 460));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await open(tester);
    await search(tester);
    lookup.suggestions.complete([AuthorLookup.choice(2, '  name  ')]);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('name'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('name'));
    await tester.pumpAndSettle();
    expect(result, (mid: 2, name: 'name'));
  });

  testWidgets(
    'dismissal cancels searches and disposes text fields after exit',
    (tester) async {
      await open(tester);
      await search(tester);
      await tester.tap(
        find.text(tr('pages.setting.pages.play_speed_set.text_2cd0f3be')),
      );
      await tester.pumpAndSettle();
      expect(lookup.token.isCancelled, isTrue);
      lookup.suggestions.completeError(StateError('late'));
      await tester.pump();
      expect(result, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
