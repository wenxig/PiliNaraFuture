import 'dart:async';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/dialog/report.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

class _Nav extends AppNavigation {
  _Nav() : super(builder: (_) => const SizedBox());
  Map<String, String>? params;
  @override
  Future<T?>? open<T>(
    RouteId id, {
    Object? arguments,
    Map<String, String>? parameters,
    bool off = false,
    bool fade = false,
    bool preventDuplicates = true,
  }) {
    expect(id, RouteId.webview);
    params = parameters;
    return null;
  }
}

const _link = 'https://example.org/report?subject=1';
Future<void> show(
  WidgetTester tester,
  OnReport report, {
  Future<void> Function()? local,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      builder: FlutterSmartDialog.init(),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => autoWrapReportDialog(
              context,
              const {
                '': {0: 'details', 1: 'spam'},
              },
              report,
              reportUrl: _link,
              blockLocally: local ?? () async {},
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('spam'));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final router = _Nav();
  setUpAll(() async {
    nav = router;
    await loadAppStrings([englishLocale]);
  });
  testWidgets(
    'the English report opens the same url and one tap pair submits once',
    (tester) async {
      final gate = Completer<LoadingState<void>>();
      var submitted = 0;
      await show(tester, (type, desc, block) {
        submitted++;
        expect(type, 1);
        expect(desc, isNull);
        expect(block, isFalse);
        return gate.future;
      });
      await tester.tap(
        find.byTooltip(tr('common.widgets.dialog.report.tooltip_9451f9fa')),
      );
      expect(router.params, {'url': _link});
      final location = tester.getCenter(find.text('OK'));
      await tester.tapAt(location);
      await tester.tapAt(location);
      await tester.pump();
      expect(submitted, 1);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      gate.complete(const Success(null));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('local block invokes only the selected store once', (
    tester,
  ) async {
    var writes = 0;
    final gate = Completer<void>();
    await show(
      tester,
      (_, _, _) => fail('no network report'),
      local: () {
        writes++;
        return gate.future;
      },
    );
    final location = tester.getCenter(
      find.text(tr('common.widgets.dialog.report.text_384a3e67')),
    );
    await tester.tapAt(location);
    await tester.tapAt(location);
    await tester.pump();
    expect(writes, 1);
    gate.complete();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
  });
  testWidgets('a replaced login cannot submit an earlier report', (
    tester,
  ) async {
    void replace() => activeAccounts.apply({
      .main: LoginAccount(
        BiliCookieJar.fromJson({'DedeUserID': '17'}),
        null,
        null,
        null,
        'test',
      ),
    }, hasLogin: true);
    replace();
    addTearDown(() => activeAccounts.restore([]));
    var submissions = 0;
    await show(tester, (a, b, c) async {
      submissions++;
      return const Success(null);
    });
    replace();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(submissions, 0);
    expect(find.byType(AlertDialog), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
