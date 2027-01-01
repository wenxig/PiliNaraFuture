import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/video/presentation/header_motion.dart';

void main() {
  testWidgets('header ticks update layout without rebuilding the tab subtree', (
    tester,
  ) async {
    var builds = 0;
    var layouts = 0;
    final header = VideoHeaderMotion(
      vsync: tester,
      toolbar: 56,
      onExpanded: () {},
    )..layout(normal: 240, tall: 500, vertical: false, reduced: false);
    addTearDown(header.dispose);
    await tester.pumpWidget(
      ListenableBuilder(
        listenable: header,
        child: Builder(
          builder: (_) {
            builds++;
            return const SizedBox();
          },
        ),
        builder: (_, body) {
          layouts++;
          return SizedBox(height: header.extent, child: body);
        },
      ),
    );
    header.reveal(vertical: true, offset: 60);
    await tester.pumpAndSettle();
    final before = layouts;
    expect(layouts, greaterThan(3));
    header.playbackChanged();
    await tester.pump();
    expect(layouts, before + 1);
    expect(builds, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'a tall clip can reverse in flight and release the pin on the final layout',
    (tester) async {
      var frames = 0;
      var expanded = 0;
      final header = VideoHeaderMotion(
        vsync: tester,
        toolbar: 56,
        onExpanded: () => expanded++,
      )..addListener(() => frames++);
      addTearDown(header.dispose);
      header
        ..layout(normal: 240, tall: 600, reduced: false, vertical: false)
        ..reveal(vertical: true, offset: 40);
      expect(header.extent, 200);
      expect(header.pinned, isTrue);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 90));
      final before = header.extent;
      expect(before, inExclusiveRange(240, 600));
      header.reveal(vertical: false, offset: 80);
      expect(header.extent, before);
      await tester.pumpAndSettle();
      expect(header.extent, 240);
      expect(header.pinned, isFalse);
      expect(expanded, 0);
      header.reveal(vertical: false, offset: 70);
      expect(header.extent, 170);
      await tester.pumpAndSettle();
      expect(expanded, 1);
      expect(frames, greaterThan(2));
    },
  );
  testWidgets(
    'a resize, reduced motion or detaching never leaves a ticker or a delayed pin',
    (tester) async {
      var frames = 0;
      final header =
          VideoHeaderMotion(
              vsync: tester,
              toolbar: 56,
              onExpanded: () {},
            )
            ..addListener(() => frames++)
            ..layout(normal: 200, tall: 500, reduced: false, vertical: false)
            ..reveal(vertical: true, offset: 0);
      await tester.pump();
      header.layout(normal: 215, tall: 600, reduced: true, vertical: true);
      expect(header.extent, 600);
      expect(header.pinned, isFalse);
      header.reveal(vertical: false, offset: 40);
      expect(header.extent, 215);
      expect(header.pinned, isFalse);
      header
        ..layout(normal: 215, tall: 600, reduced: false, vertical: false)
        ..reveal(vertical: true, offset: null);
      expect(header.extent, 600);
      expect(header.pinned, isFalse);
      header
        ..reveal(vertical: false, offset: 0)
        ..dispose();
      final saved = frames;
      await tester.pumpAndSettle();
      expect(frames, saved);
    },
  );
}
