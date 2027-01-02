import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tabs.dart';
import 'package:pilinarafuture/features/video/presentation/episode_offsets.dart';
import 'package:pilinarafuture/features/video/presentation/episode_scrolls.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';

Widget _list(EpisodeScrolls group, int section) => ListView(
  key: ValueKey(section),
  controller: group.controller(section),
  children: const [SizedBox(height: 2400)],
);

void main() {
  test('the painted item and the scroll target share multipart heights', () {
    final items = <BaseEpisodeItem>[
      EpisodeItem(),
      EpisodeItem(pages: [Part(), Part()]),
      Part(),
      Part(),
    ];
    double? offset(int index, {bool reversed = false}) => EpisodeLayout.offset(
      items,
      index,
      viewport: 210,
      reversed: reversed,
      safeBottom: 24,
    );
    expect(offset(-1), isNull);
    expect(offset(4), isNull);
    expect(offset(2), 7 + 112 + 167);
    expect(offset(1, reversed: true), 100 + 24 + 112 + 167 - 210);
    expect(items.map(EpisodeLayout.height), [112, 167, 112, 112]);
  });

  test('horizontal separators count only between two adjacent cards', () {
    double at(int index, double gap) => calcPageItemOffset(
      index: index,
      itemCount: 6,
      extent: 150,
      viewportDimension: 400,
      separator: gap,
    );
    expect(at(0, 0), 0);
    expect(at(5, 0), 500);
    expect(at(5, 12), 560);
    expect(at(1, 12), 87);
  });

  for (final reduced in [true, false]) {
    testWidgets(
      'a newly attached tab is located at its first layout, reduced=$reduced',
      (tester) async {
        final scrolls = EpisodeScrolls();
        final tabs = AppTabController(
          length: 4,
          vsync: tester,
          reduceMotion: () => reduced,
        );
        addTearDown(scrolls.dispose);
        addTearDown(tabs.dispose);
        tabs.addListener(() => scrolls.select(tabs.index));
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: TabBarView(
                controller: tabs,
                children: [
                  for (var i = 0; i < 4; i++) _list(scrolls, i),
                ],
              ),
            ),
          ),
        );
        final page = scrolls.controller(3);
        expect(page.hasClients, isFalse);
        tabs.animateTo(3);
        var hits = 0;
        scrolls.reveal(
          3,
          target: (position) {
            expect(position.hasContentDimensions, isTrue);
            hits++;
            return 470;
          },
        );
        await tester.pump();
        if (reduced) {
          expect(page.offset, 470);
          expect(page.position.isScrollingNotifier.value, isFalse);
        } else {
          // A non-adjacent switch mounts the destination only after the
          // pager has moved its current child next to the destination.
          for (var frame = 0; frame < 10 && !page.hasClients; frame++) {
            await tester.pump(const Duration(milliseconds: 16));
          }
          expect(hits, 1);
          expect(page.position.isScrollingNotifier.value, isTrue);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 90));
          expect(page.offset, inExclusiveRange(0, 470));
        }
        await tester.pumpAndSettle();
        expect(hits, 1);
        expect(page.offset, 470);
        tabs.animateTo(0);
        await tester.pumpAndSettle();
        expect(scrolls.controller(0).offset, 0);
      },
    );
  }
  testWidgets(
    'an older request cannot target a different section after reordering or detach',
    (tester) async {
      final group = EpisodeScrolls();
      Future<void> show(List<int> order) => tester.pumpWidget(
        MaterialApp(
          home: Column(
            children: [
              for (final key in order)
                Expanded(key: ValueKey(key), child: _list(group, key)),
            ],
          ),
        ),
      );
      group
        ..reveal(2, target: (_) => fail('superseded'))
        ..select(0)
        ..reveal(0, target: (_) => fail('superseded'))
        ..reveal(0, target: (_) => 900, animate: false);
      await show([2, 0]);
      expect(group.controller(0).offset, 900);
      expect(group.controller(2).offset, 0);
      await show([0]);
      group.reveal(2, target: (_) => 1e8, animate: false);
      await tester.pump();
      await show([0, 2]);
      final second = group.controller(2);
      expect(second.offset, second.position.maxScrollExtent);
      expect(group.controller(0).offset, 900);
      group.reveal(0, target: (_) => fail('disposed'));
      await tester.pumpWidget(const SizedBox());
      group.dispose();
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
}
