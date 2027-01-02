import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/image/image_save.dart';
import 'package:pilinarafuture/design/route_result.dart';

void main() {
  testWidgets(
    'a large cover opens inside its owning navigator and stale actions cannot dismiss a new route',
    (tester) async {
      tester.view.physicalSize = const Size(580, 310);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final inner = GlobalKey<NavigatorState>();
      final outer = GlobalKey<NavigatorState>();
      final title = 'Title ' * 80;
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: outer,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: Navigator(
            key: inner,
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () =>
                      showPgcCover(context, title: title, cover: null),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(outer.currentState!.canPop(), isFalse);
      expect(inner.currentState!.canPop(), isTrue);
      final previous = tester.element(
        find.text(title, findRichText: true).first,
      );
      inner.currentState!.push(
        MaterialPageRoute<void>(builder: (_) => const Text('next')),
      );
      await tester.pumpAndSettle();
      expect(dismissRoute(previous), isFalse);
      expect(find.text('next'), findsOneWidget);
      inner.currentState!.pop();
      await tester.pumpAndSettle();
      expect(dismissRoute(previous), isTrue);
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
