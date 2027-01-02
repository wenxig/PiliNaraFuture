import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/pull_mark.dart';
import 'package:pilinarafuture/presentation/refresh.dart';

void main() {
  late GlobalKey<AppRefreshState> key;
  late List<Completer<void>> calls;
  late int builds;
  late Widget rows;
  setUp(() {
    key = GlobalKey<AppRefreshState>();
    calls = [];
    builds = 0;
    rows = Builder(
      builder: (_) {
        builds++;
        return ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics(),
          ),
          itemCount: 32,
          itemExtent: 48,
          itemBuilder: (_, index) => Text('row $index'),
        );
      },
    );
  });
  Widget body({
    bool reduced = false,
    bool active = true,
    double gap = 20,
    RefreshCallback? load,
  }) => MaterialApp(
    home: Scaffold(
      body: MediaQuery(
        data: MediaQueryData(disableAnimations: reduced),
        child: TickerMode(
          enabled: active,
          child: AppRefresh(
            key: key,
            gap: gap,
            onRefresh:
                load ??
                () {
                  final request = Completer<void>();
                  calls.add(request);
                  return request.future;
                },
            child: rows,
          ),
        ),
      ),
    ),
  );
  testWidgets(
    'load starts immediately, callers share completion, exit can be interrupted',
    (t) async {
      await t.pumpWidget(body());
      final refresh = key.currentState!;
      final first = refresh.show();
      expect(calls, hasLength(1));
      expect(identical(first, refresh.show()), isTrue);
      await t.pump();
      await t.pump(const Duration(milliseconds: 35));
      expect(
        t.getTopLeft(find.byType(RefreshProgressIndicator)).dy,
        lessThan(20),
      );
      await t.pump(const Duration(milliseconds: 180));
      expect(
        t.getTopLeft(find.byType(RefreshProgressIndicator)).dy,
        closeTo(20, .001),
      );
      final before = builds;
      calls.single.complete();
      await t.pump();
      await first;
      await t.pump(const Duration(milliseconds: 30));
      expect(find.byType(PullMark), findsOneWidget);
      expect(builds, before);
      final second = refresh.show();
      expect(calls, hasLength(2));
      await t.pump();
      await t.pump(const Duration(milliseconds: 220));
      expect(find.byType(PullMark), findsOneWidget);
      calls.last.complete();
      await t.pumpAndSettle();
      await second;
      expect(find.byType(PullMark), findsNothing);
      expect(t.takeException(), isNull);
    },
  );

  testWidgets(
    'reduced mode cancels travel and loops, hidden exits release their subtree',
    (t) async {
      await t.pumpWidget(body());
      final result = key.currentState!.show();
      await t.pump();
      await t.pump(const Duration(milliseconds: 20));
      await t.pumpWidget(body(reduced: true));
      await t.pumpAndSettle();
      expect(
        t.getTopLeft(find.byType(RefreshProgressIndicator)).dy,
        closeTo(20, .01),
      );
      expect(
        t
            .widget<RefreshProgressIndicator>(
              find.byType(RefreshProgressIndicator),
            )
            .value,
        isNotNull,
      );
      await t.pumpWidget(body(active: false));
      calls.single.complete();
      await t.pump();
      await result;
      await t.pumpWidget(body());
      expect(find.byType(PullMark), findsNothing);
    },
  );

  testWidgets(
    'disposal never strands a pending caller and late loads cannot dismiss the next page',
    (t) async {
      await t.pumpWidget(body());
      final first = key.currentState!.show();
      await t.pump();
      await t.pumpWidget(const SizedBox.shrink());
      await first;
      await t.pumpWidget(body());
      final second = key.currentState!.show();
      calls.first.complete();
      await t.pump();
      expect(find.byType(PullMark), findsOneWidget);
      calls.last.complete();
      await t.pumpAndSettle();
      await second;
      expect(t.takeException(), isNull);
    },
  );

  testWidgets('both sync errors and async errors can be retried', (t) async {
    await t.pumpWidget(body(load: () => throw StateError('sync')));
    await expectLater(key.currentState!.show(), throwsStateError);
    await t.pumpAndSettle();
    expect(find.byType(PullMark), findsNothing);
    await t.pumpWidget(body());
    final result = expectLater(key.currentState!.show(), throwsStateError);
    calls.single.completeError(StateError('async'));
    await t.pumpAndSettle();
    await result;
    expect(find.byType(PullMark), findsNothing);
  });

  testWidgets(
    'a real vertical pull follows the finger and commits at the configured distance',
    (t) async {
      await t.pumpWidget(body(gap: 100));
      Future<void> drag(double distance) async {
        final g = await t.startGesture(const Offset(120, 80));
        await g.moveBy(const Offset(0, 30));
        await t.pump(const Duration(milliseconds: 40));
        await g.moveBy(Offset(0, distance - 30));
        await t.pump(const Duration(milliseconds: 40));
        expect(find.byType(PullMark), findsOneWidget);
        expect(
          t.getTopLeft(find.byType(RefreshProgressIndicator)).dy,
          // Clamping at the edge can consume a fractional logical pixel.
          closeTo(distance - PullMark.diameter, 1),
        );
        await g.up();
        await t.pump();
      }

      await drag(90);
      await t.pumpAndSettle();
      expect(calls, isEmpty);
      expect(find.byType(PullMark), findsNothing);
      await t.pumpWidget(body(gap: 20, reduced: true));
      await drag(90);
      expect(calls, hasLength(1));
      calls.single.complete();
      await t.pumpAndSettle();
      expect(find.byType(PullMark), findsNothing);
    },
  );
}
