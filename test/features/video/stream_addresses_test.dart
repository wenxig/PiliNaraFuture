import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/video/presentation/stream_addresses.dart';

void main() {
  testWidgets(
    'stream edits return only confirmed values without affecting the parent',
    (tester) async {
      late BuildContext host;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              host = context;
              return const Scaffold(body: Text('player'));
            },
          ),
        ),
      );
      Future<StreamAddresses?> open() =>
          editStreamAddresses(host, video: 'old-video', audio: 'old-audio');
      final cancelled = open();
      await tester.pumpAndSettle();
      expect(find.text('old-video'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'not applied');
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(await cancelled, isNull);
      final edited = open();
      await tester.pumpAndSettle();
      expect(find.text('old-video'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, 'new-video');
      await tester.enterText(find.byType(TextFormField).last, 'new-audio');
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      expect(await edited, (video: 'new-video', audio: 'new-audio'));
      expect(find.text('player'), findsOneWidget);
    },
  );
}
