import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/confirm_dialog.dart';
import 'package:pilinarafuture/features/favorites/presentation/watch_status.dart';

void main() {
  testWidgets('outgoing confirmation cannot pop its page or run twice', (
    tester,
  ) async {
    final results = <bool>[];
    var confirmed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => TextButton(
                  onPressed: () async {
                    results.add(
                      await showConfirmDialog(
                        context: context,
                        title: const Text('confirm'),
                        onConfirm: () => confirmed++,
                      ),
                    );
                  },
                  child: const Text('page'),
                ),
              ),
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    Future<void> tap(String text) async {
      await tester.tap(find.text(text));
      await tester.pumpAndSettle();
    }

    await tap('open');
    await tap('page');
    await tap('取消');
    await tap('page');
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tap('page');
    final button = tester.widget<TextButton>(
      find.widgetWithText(TextButton, '确认'),
    );
    button.onPressed!();
    button.onPressed!();
    await tester.pumpAndSettle();
    expect(confirmed, 1);
    expect(results, [false, false, true]);
    expect(find.text('page'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('progress choices share wire values and skip the active status', (
    tester,
  ) async {
    final events = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showPgcFollowDialog(
              context: context,
              target: FollowTarget.anime,
              followStatus: WatchStatus.watching.code,
              onUpdateStatus: events.add,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    for (final (label, code) in [('看过', 3), ('想看', 1), ('取消追番', -1)]) {
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check), findsOneWidget);
      await tester.tap(find.textContaining('在看'));
      await tester.pumpAndSettle();
      expect(find.byType(SimpleDialog), findsOneWidget);
      await tester.tap(find.textContaining(label));
      await tester.pumpAndSettle();
      expect(events.last, code);
    }
    expect(events, [3, 1, -1]);
  });
}
