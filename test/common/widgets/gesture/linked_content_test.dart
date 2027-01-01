import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/gesture/linked_content.dart';

void main() {
  testWidgets(
    'unmounted text does not finish a gesture and only the active owner may navigate',
    (tester) async {
      final taps = <int>[];
      late TextLinks current;
      final a = Object(), b = Object();
      Future<void> pump(Object owner, int index) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: LinkBuilder(
                linkOwner: owner,
                builder: (_, links) {
                  current = links;
                  return Text.rich(
                    TextSpan(
                      text: 'interactive',
                      recognizer: links.tap()..onTap = () => taps.add(index),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await pump(a, 1);
      final pending = current.begin();
      final down = await tester.startGesture(
        tester.getCenter(find.text('interactive', findRichText: true).first),
      );
      await pump(a, 2);
      await down.up();
      expect(taps, isEmpty);
      expect(pending(), isTrue);
      final next = current.begin();
      expect(pending(), isFalse);
      await pump(b, 3);
      await pump(a, 4);
      expect(next(), isFalse);
      await tester.tap(find.text('interactive', findRichText: true).first);
      expect(taps, [4]);
      final last = current.begin();
      await tester.pumpWidget(const SizedBox());
      expect(last(), isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
