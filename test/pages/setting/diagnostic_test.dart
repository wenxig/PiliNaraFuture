import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/setting/pages/logs.dart';
import 'package:pilinarafuture/services/error_reporting.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await loadChineseStrings();
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });

  Report log(int index) => Report(
    'error $index',
    null,
    DateTime(2026, 1, 1, 0, index),
    const {},
    const {},
    const {},
    null,
  );

  for (final reduced in [false, true]) {
    testWidgets(
      'a disclosure can reverse without opening the next log ($reduced)',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: LogsPage(read: () async => [log(1), log(2)]),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('错误详情'), findsNothing);
        await tester.tap(find.byTooltip('展开').first);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 48));
        expect(find.text('错误详情'), findsOneWidget);
        expect(find.byTooltip('展开'), findsOneWidget);
        await tester.tap(find.byTooltip('收起'));
        await tester.pump();
        if (reduced) expect(find.text('错误详情'), findsNothing);
        await tester.pumpAndSettle();
        expect(find.text('错误详情'), findsNothing);
        expect(find.byTooltip('展开'), findsNWidgets(2));
      },
    );
  }

  testWidgets('clear prevents an older file read from restoring deleted logs', (
    tester,
  ) async {
    final read = Completer<List<Report>>();
    var cleared = false;
    await tester.pumpWidget(
      MaterialApp(
        home: LogsPage(
          read: () => read.future,
          clear: () async => cleared = true,
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text(tr('pages.setting.pages.logs.text_cca50ac5')));
    await tester.pumpAndSettle();
    expect(cleared, isTrue);
    read.complete([log(1)]);
    await tester.pumpAndSettle();
    expect(find.text('error 1'), findsNothing);
  });
}
