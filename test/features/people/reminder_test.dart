import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/people/application/reminder.dart';
import 'package:pilinarafuture/features/people/presentation/reminders.dart';
import 'package:pilinarafuture/models_new/space/space/reservation_card_list.dart';

ReservationCardItem _card([int id = 0]) => ReservationCardItem.fromJson({
  'name': '特别节目 $id',
  'sid': id,
  'total': 3,
  'is_follow': 0,
  'dynamic_id': '42',
  'lottery_prize_info': {'text': '奖品说明', 'jump_url': 'https://example.com'},
});

void main() {
  test(
    'only acknowledged reminders update a count and no command is duplicated',
    () async {
      final writes = <(int, bool, Completer<LoadingState<void>>)>[];
      var current = true;
      final item = SpaceReminder(
        _card(81),
        current: () => current,
        update: ({required sid, required isFollow}) {
          final result = Completer<LoadingState<void>>();
          writes.add((sid, isFollow, result));
          return result.future;
        },
      );
      final first = item.toggle();
      expect(item.status.peek().pending, isTrue);
      expect((await item.toggle()).isSuccess, isFalse);
      expect(writes.single.$1, 81);
      expect(writes.single.$2, isFalse);
      writes.single.$3.complete(const Success(null));
      await first;
      expect(item.status.peek(), (booked: true, total: 4, pending: false));
      expect(item.card.total, 3);
      final second = item.toggle();
      expect(writes.last.$2, isTrue);
      writes.last.$3.complete(const Failure('offline'));
      await second;
      expect(item.status.peek(), (booked: true, total: 4, pending: false));
      final last = item.toggle();
      current = false;
      writes.last.$3.complete(const Success(null));
      expect((await last).isSuccess, isFalse);
      expect(item.status.peek(), (booked: true, total: 4, pending: false));
    },
  );

  for (final reduced in [false, true]) {
    testWidgets(
      'a long list scrolls with large text on a small phone, reduced = $reduced',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(320, 540);
        addTearDown(tester.view.resetDevicePixelRatio);
        addTearDown(tester.view.resetPhysicalSize);
        final opened = <String>[];
        final items = List.generate(
          14,
          (index) => SpaceReminder(
            _card(index),
            current: () => true,
            update: ({required sid, required isFollow}) async =>
                const Success(null),
          ),
        );
        await tester.pumpWidget(
          MaterialApp(
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
                disableAnimations: reduced,
              ),
              child: child!,
            ),
            home: Scaffold(
              body: SpaceRemindersButton(items: items, openDynamic: opened.add),
            ),
          ),
        );
        await tester.tap(find.byType(SpaceRemindersButton));
        await tester.pumpAndSettle();
        expect(find.text('特别节目 0'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.open_in_browser).first);
        expect(opened, ['42']);
        await tester.tap(find.text('预约').first);
        await tester.pumpAndSettle();
        expect(find.text('已预约'), findsOneWidget);
        expect(find.text('4人预约'), findsOneWidget);
        await tester.scrollUntilVisible(find.text('特别节目 13'), 320);
        await tester.pumpAndSettle();
        expect(find.text('特别节目 13'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
