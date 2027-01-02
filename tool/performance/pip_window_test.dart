import 'dart:convert';

import 'package:flutter/rendering.dart' show RenderProxyBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/window.dart';
import 'package:pilinarafuture/features/player/presentation/window_geometry.dart';
import 'package:pilinarafuture/features/player/presentation/window_transition.dart';
import 'package:pilinarafuture/state/signals.dart';

class _Counts {
  int builds = 0;
  int layouts = 0;
  final phases = <String, Map<String, int>>{};

  void record(String name) {
    phases[name] = {'builds': builds, 'layouts': layouts};
    builds = 0;
    layouts = 0;
  }
}

class _Probe extends SingleChildRenderObjectWidget {
  const _Probe(this.counts)
    : super(child: const SizedBox.expand(key: ValueKey('texture')));
  final _Counts counts;

  @override
  RenderProxyBox createRenderObject(BuildContext context) =>
      _LayoutProbe(counts);
}

class _LayoutProbe extends RenderProxyBox {
  _LayoutProbe(this.counts);
  final _Counts counts;

  @override
  void performLayout() {
    counts.layouts++;
    super.performLayout();
  }
}

/// Compare work counts with the same logical frames, not debug-mode elapsed times.
void main() {
  for (final interval in [16667, 8333]) {
    testWidgets('mini player video subtree, frame interval ${interval}us', (
      tester,
    ) async {
      const size = Size(412, 915);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      addTearDown(tester.view.reset);
      final frame = Duration(microseconds: interval);
      final steps = (500000 / interval).round();
      Future<void> runFrames() async {
        for (var i = 0; i < steps; i++) {
          await tester.pump(frame);
        }
      }

      PipWindowMemory.scale = 1;
      PipWindowMemory.position = null;
      final counts = _Counts();
      const source = Rect.fromLTWH(0, 40, 412, 231.75);
      final transition = PipTransitionCoordinator()
        ..beginEnter(sourceRect: source);
      await tester.pumpWidget(
        MaterialApp(
          home: Stack(
            children: [
              PipWindow(
                nativePip: signal(false),
                player: () => null,
                onClose: () {},
                onTapToReturn: () {},
                onDispose: () {},
                isVertical: false,
                transition: transition,
                videoPlayerBuilder: (_, _, _) {
                  counts.builds++;
                  return _Probe(counts);
                },
              ),
            ],
          ),
        ),
      );
      await runFrames();
      expect(transition.phase, PipPhase.active);
      counts.record('enter');
      final texture = find.byKey(const ValueKey('texture'));
      final before = tester.getCenter(texture);
      final drag = await tester.startGesture(before);
      await drag.moveBy(const Offset(-24, -24));
      await tester.pump(frame);
      for (var i = 0; i < 24; i++) {
        await drag.moveBy(const Offset(-2, -3));
        await tester.pump(frame);
      }
      await drag.up();
      await runFrames();
      final after = tester.getCenter(texture);
      expect(after.dx, lessThan(before.dx - 35));
      expect(after.dy, lessThan(before.dy - 55));
      counts.record('drag');
      await tester.tapAt(after);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tapAt(after);
      await tester.pump();
      await runFrames();
      expect(PipWindowMemory.scale, 1.5);
      counts.record('resize');
      expect(transition.beginRestore(), isTrue);
      var attached = false;
      transition.attachRestorePage(
        targetRect: source,
        onCompleted: () => attached = true,
      );
      await tester.pump();
      await runFrames();
      expect(attached, isTrue);
      counts.record('restore');
      for (final phase in ['enter', 'resize', 'drag', 'restore']) {
        final expected = phase == 'enter' || phase == 'resize' ? 1 : 0;
        expect(counts.phases[phase], {
          'builds': expected,
          'layouts': expected,
        }, reason: phase);
      }
      debugPrint(
        'PNF_PIP ${jsonEncode({'intervalUs': interval, 'framesPerPhase': steps, 'counts': counts.phases})}',
      );
      await tester.pumpWidget(const SizedBox());
      transition.dispose();
    });
  }
}
