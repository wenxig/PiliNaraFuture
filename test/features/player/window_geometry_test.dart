import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/window.dart';
import 'package:pilinarafuture/features/player/presentation/window_geometry.dart';
import 'package:pilinarafuture/features/player/presentation/window_transition.dart';
import 'package:pilinarafuture/state/signals.dart';

void main() {
  const screen = Size(412, 915);
  setUp(() {
    PipWindowMemory.scale = 1;
    PipWindowMemory.position = const Offset(64, 160);
  });
  tearDown(() {
    PipWindowMemory.scale = 1;
    PipWindowMemory.position = null;
  });

  testWidgets(
    'pinch keeps its anchor, can return to one and commits a single final extent',
    (tester) async {
      var sizes = 0;
      final geometry = PipWindowGeometry(vsync: tester, onResize: () => sizes++)
        ..configure(screen, vertical: false, reduced: false);
      addTearDown(geometry.dispose);
      final start = geometry.rect;
      const point = Offset(50, 56);
      geometry.grab(point);
      for (final scale in [1.01, 1.3, 1.46, 1.12, 1.0, 1.2]) {
        geometry.move(Offset.zero, scale);
        expect(geometry.rect.width, closeTo(200 * scale, .001));
        expect(
          (geometry.rect.topLeft + point * scale - start.topLeft - point)
              .distance,
          lessThan(.001),
        );
        expect(geometry.texture, start.size);
      }
      geometry.release(Offset.zero);
      expect(sizes, 1);
      expect(geometry.texture.width, closeTo(240, .001));
    },
  );

  testWidgets(
    'edge settling yields to a new drag and reduced motion finishes a resize',
    (tester) async {
      final geometry = PipWindowGeometry(vsync: tester, onResize: () {})
        ..configure(screen, vertical: false, reduced: false)
        ..grab(Offset.zero)
        ..move(const Offset(-47, 0), 1)
        ..release(const Offset(-300, 0));
      addTearDown(geometry.dispose);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 35));
      expect(geometry.rect.left, inExclusiveRange(8, 17));
      final left = geometry.rect.left;
      geometry
        ..grab(Offset.zero)
        ..move(const Offset(35, 0), 1)
        ..release(Offset.zero);
      await tester.pumpAndSettle();
      expect(geometry.rect.left, closeTo(left + 35, .001));
      geometry.toggle();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 65));
      expect(geometry.rect.width, inExclusiveRange(200, 300));
      geometry.configure(screen, vertical: false, reduced: true);
      expect(geometry.rect.width, closeTo(300, .001));
      expect(geometry.texture, geometry.rect.size);
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    },
  );

  testWidgets(
    'restore while entering starts on the last rendered rectangle, even after a target correction',
    (tester) async {
      final transition = PipTransitionCoordinator()
        ..beginEnter(sourceRect: const Rect.fromLTWH(20, 30, 400, 224));
      final surface = GlobalKey();
      await tester.pumpWidget(_host(transition, surface));
      Rect visible() {
        final finder = find.byKey(surface);
        return Rect.fromPoints(
          tester.getTopLeft(finder),
          tester.getBottomRight(finder),
        );
      }

      await tester.pump(const Duration(milliseconds: 65));
      final first = visible();
      expect(first.width, inExclusiveRange(200, 400));
      transition.beginRestore();
      await tester.pump();
      expect(visible(), first);
      await tester.pump(const Duration(milliseconds: 40));
      final second = visible();
      var ready = false;
      transition.attachRestorePage(
        targetRect: const Rect.fromLTWH(80, 40, 360, 201.6),
        onCompleted: () => ready = true,
      );
      await tester.pump();
      expect(visible(), second);
      await tester.pumpAndSettle();
      expect(ready, isTrue);
      await tester.pumpWidget(const SizedBox());
      transition.dispose();
    },
  );

  testWidgets(
    'reduce motion skips both flights and resolves the restore handshake once',
    (tester) async {
      final transition = PipTransitionCoordinator()
        ..beginEnter(sourceRect: const Rect.fromLTWH(0, 0, 500, 280));
      final surface = GlobalKey();
      await tester.pumpWidget(_host(transition, surface, reduce: true));
      expect(transition.phase, PipPhase.active);
      expect(tester.getTopLeft(find.byKey(surface)), const Offset(64, 160));
      var completions = 0;
      transition
        ..beginRestore()
        ..attachRestorePage(onCompleted: () => completions++);
      await tester.pump();
      expect(transition.phase, PipPhase.hidden);
      expect(completions, 1);
      await tester.pumpWidget(const SizedBox());
      transition.dispose();
    },
  );
}

Widget _host(
  PipTransitionCoordinator transition,
  Key key, {
  bool reduce = false,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: MediaQuery(
    data: MediaQueryData(size: const Size(412, 915), disableAnimations: reduce),
    child: Stack(
      children: [
        PipWindow(
          transition: transition,
          nativePip: signal(false),
          isVertical: false,
          onClose: () {},
          onDispose: () {},
          onTapToReturn: () {},
          player: () => null,
          videoPlayerBuilder: (_, _, _) => SizedBox.expand(key: key),
        ),
      ],
    ),
  ),
);
