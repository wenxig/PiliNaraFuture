import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'sample.dart';

import 'package:pilinarafuture/features/live/application/chat.dart';
import 'package:pilinarafuture/features/live/domain/event.dart';
import 'package:pilinarafuture/features/live/presentation/chat_feed.dart';
import 'package:pilinarafuture/features/live/presentation/chat_list.dart';

void main() {
  test(
    'history can arrive after live data, repeat IDs and have missing IDs',
    () {
      final log = ChatHistory(capacity: 5);
      expect(log.append(sample(4)), isTrue);
      expect(log.append(sample('4')), isFalse);
      log.prepend([sample(1), sample(2), sample(3), sample('4')]);
      final before = log.snapshot();
      expect(before.map((x) => (x.entry as PublicMessage).message.extra.id), [
        4,
        3,
        2,
        1,
      ]);
      expect(before.map((x) => x.ordinal), [1, 0, -1, -2]);
      for (final id in [0, '0', '', '', 1, 2]) {
        expect(log.append(sample(id)), isTrue);
      }
      expect(log.prepend([sample(13)]), isFalse);
      expect(log.length, 5);
      expect(before.length, 4);
      expect(
        log.snapshot().map((x) => (x.entry as PublicMessage).message.extra.id),
        [2, 1, '', '', '0'],
      );
      log.clear();
      expect(log.append(sample(1)), isTrue);
    },
  );

  testWidgets(
    'one update per frame and bounded storage while paused for reading, menus or background',
    (tester) async {
      final feed = ChatFeed();
      var updates = 0;
      feed.addListener(() => updates++);
      for (var i = 1; i <= 2000; i++) {
        feed.append(sample(i));
      }
      expect(updates, 0);
      await tester.pump();
      expect(updates, 1);
      expect(feed.lines.length, 500);
      final frame = feed.lines;
      feed.readOlder();
      final closeMenu = feed.hold();
      feed.hidden = true;
      for (var i = 2001; i <= 20000; i++) {
        feed.append(sample(i));
      }
      await tester.pump();
      expect(feed.lines, same(frame));
      feed.follow();
      closeMenu();
      closeMenu();
      await tester.pump();
      expect(updates, 1);
      feed.hidden = false;
      await tester.pump();
      expect(updates, 2);
      expect(feed.lines.length, 500);
      expect(
        (feed.lines.first.entry as PublicMessage).message.text,
        'msg 20000',
      );
      final stale = feed.hold();
      feed.reset();
      final current = feed.hold();
      stale();
      feed.append(sample(20000));
      await tester.pump();
      expect(feed.lines, isEmpty);
      current();
      await tester.pump();
      expect(feed.lines.length, 1);
      feed
        ..append(sample(20001))
        ..dispose();
      await tester.pump();
      expect(updates, 4);
    },
  );

  late ChatFeed feed;
  late int built;
  Widget row(BuildContext context, ChatEntry entry) {
    built++;
    final msg = (entry as PublicMessage).message;
    return SizedBox(
      height: msg.extra.id.hashCode.isEven ? 32 : 44,
      child: Text(msg.text),
    );
  }

  Widget page({bool reduced = false}) => Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: reduced),
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 280,
          height: 260,
          child: LiveChatList(
            feed: feed,
            rowBuilder: row,
            jumpButton: (jump) => GestureDetector(
              onTap: jump,
              child: const SizedBox(
                width: 100,
                height: 44,
                child: Text('jump'),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  setUp(() {
    feed = ChatFeed();
    built = 0;
  });
  tearDown(() => feed.dispose());

  testWidgets(
    'short lists start at the top and retained rows stay mounted through a live arrival',
    (tester) async {
      feed.prepend([sample(1), sample(2)]);
      await tester.pumpWidget(page());
      expect(tester.getTopLeft(find.text('msg 1')).dy, 0);
      final second = tester.element(find.text('msg 2'));
      expect(built, 2);
      feed.append(sample(3));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 45));
      final entering = tester.getSize(find.byType(ListView)).height;
      await tester.pumpAndSettle();
      expect(
        tester.getSize(find.byType(ListView)).height,
        greaterThan(entering),
      );
      expect(tester.element(find.text('msg 2')), same(second));
      expect(built, 3);
    },
  );

  testWidgets(
    'large variable-height chat stays lazy, reading position freezes and jumping reveals the latest row',
    (tester) async {
      feed.prepend([for (var i = 1; i <= 500; i++) sample(i)]);
      await tester.pumpWidget(page());
      expect(built, lessThan(45));
      expect(find.text('msg 500'), findsOneWidget);
      expect(tester.getBottomLeft(find.text('msg 500')).dy, closeTo(260, .5));
      await tester.drag(find.byType(ListView), const Offset(0, 240));
      await tester.pumpAndSettle();
      expect(feed.reading.value, isTrue);
      final position = tester
          .state<ScrollableState>(find.byType(Scrollable))
          .position;
      final pixels = position.pixels;
      final frozen = feed.lines;
      expect(pixels, greaterThan(0));
      for (var i = 501; i <= 1200; i++) {
        feed.append(sample(i));
      }
      await tester.pumpAndSettle();
      expect(feed.lines, same(frozen));
      expect(position.pixels, pixels);
      await tester.tap(find.text('jump'));
      await tester.pumpAndSettle();
      expect(feed.reading.value, isFalse);
      expect(position.pixels, 0);
      expect(tester.getBottomLeft(find.text('msg 1200')).dy, closeTo(260, .5));
    },
  );

  testWidgets(
    'reduced motion applies immediately even in the middle of an entrance',
    (tester) async {
      await tester.pumpWidget(page());
      feed.append(sample(1));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 32));
      await tester.pumpWidget(page(reduced: true));
      final height = tester.getSize(find.byType(ListView)).height;
      expect(height, tester.getSize(find.text('msg 1')).height);
      feed.append(sample(2));
      await tester.pump();
      expect(
        tester.getSize(find.byType(ListView)).height,
        height + 6 + tester.getSize(find.text('msg 2')).height,
      );
    },
  );
}
