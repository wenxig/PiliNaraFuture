import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/features/replies/presentation/ai_reply_filter.dart';

void main() {
  const first = ValueKey('first');
  const next = ValueKey('next');
  int taps = 0;
  Widget list(Future<Json> decision) => MediaQuery(
    data: const MediaQueryData(),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: ListView(
        children: [
          ReplyFilterTransition(
            decision: decision,
            child: GestureDetector(
              key: first,
              behavior: HitTestBehavior.opaque,
              onTap: () => taps++,
              child: const SizedBox(height: 120),
            ),
          ),
          const SizedBox(key: next, height: 60),
        ],
      ),
    ),
  );

  testWidgets(
    'pending reply stays interactive and the next row moves throughout removal',
    (tester) async {
      final result = Completer<Json>();
      await tester.pumpWidget(list(result.future));
      double nextY() => tester.getTopLeft(find.byKey(next)).dy;
      final start = nextY();
      expect(start, 120);
      await tester.tap(find.byKey(first));
      expect(taps, 1);
      result.complete({'filtered': true});
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      final y = nextY();
      expect(y, inExclusiveRange(0, start));
      expect(tester.getTopLeft(find.byKey(first)).dx, lessThan(0));
      await tester.pump(const Duration(milliseconds: 90));
      expect(nextY(), inExclusiveRange(0, y));
      await tester.pumpAndSettle();
      expect(nextY(), 0);
      expect(find.byKey(first), findsNothing);
    },
  );

  testWidgets(
    'late results cannot hide a replacement; a cached hit starts collapsed',
    (tester) async {
      final stale = Completer<Json>();
      final current = Completer<Json>();
      await tester.pumpWidget(list(stale.future));
      await tester.pumpWidget(list(current.future));
      stale.complete({'filtered': true});
      current.complete({'filtered': false});
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byKey(next)).dy, 120);
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(list(SynchronousFuture({'filtered': true})));
      expect(tester.getTopLeft(find.byKey(next)).dy, 0);
    },
  );
}
