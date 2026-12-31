import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/pages/video/send_danmaku/view.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  for (final dismiss in [false, true]) {
    testWidgets(
      'a late acknowledgment cannot erase new input or pop a different page, dismiss=$dismiss',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            builder: FlutterSmartDialog.init(),
            home: const Scaffold(body: Text('player')),
          ),
        );
        final page = tester.element(find.byType(Scaffold));
        final drafts = <String>[];
        final sent = <VideoMessage>[];
        final receipt = Completer<LoadingState<void>>();
        final nav = Navigator.of(page)
          ..push(
            PublishRoute<void>(
              pageBuilder: (_, _, _) => SendDanmakuPanel(
                onSave: drafts.add,
                send: (draft) {
                  sent.add(draft);
                  return receipt.future;
                },
              ),
            ),
          );
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'first');
        await tester.pump();
        await tester.tap(find.byIcon(Icons.send));
        await tester.pump();
        expect(sent.single, (
          text: 'first',
          mode: 1,
          fontSize: 25,
          color: Colors.white,
        ));
        await tester.enterText(find.byType(TextField), 'second');
        await tester.testTextInput.receiveAction(TextInputAction.send);
        await tester.pump();
        expect(sent, hasLength(1));
        if (dismiss) {
          nav.pop();
          await tester.pumpAndSettle();
        }
        receipt.complete(const Success(null));
        await tester.pump();
        if (!dismiss) {
          expect(find.text('second'), findsOneWidget);
          unawaited(SmartDialog.dismiss(status: SmartStatus.allToast));
          nav.pop();
          await tester.pumpAndSettle();
        }
        expect(drafts, ['second']);
        expect(find.text('player'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
