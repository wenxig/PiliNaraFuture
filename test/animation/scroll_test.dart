import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'return to top honors reduced motion and repeated targets ($reduced)',
      (t) async {
        final scroll = ScrollController();
        addTearDown(scroll.dispose);
        await scroll.animToTop();
        await t.pumpWidget(
          MediaQuery(
            data: MediaQueryData(disableAnimations: reduced),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: ListView(
                controller: scroll,
                children: const [SizedBox(height: 10000)],
              ),
            ),
          ),
        );
        scroll.jumpTo(500);
        final result = scroll.animToTop();
        await t.pump();
        await t.pump(const Duration(milliseconds: 40));
        expect(scroll.offset, reduced ? isZero : inExclusiveRange(0, 500));
        await scroll.animTo(150, duration: Duration.zero);
        await result;
        await t.pumpAndSettle();
        expect(scroll.offset, 150);
        scroll.jumpTo(8500);
        await scroll.animToTop();
        expect(scroll.offset, 0);
      },
    );
  }
}
