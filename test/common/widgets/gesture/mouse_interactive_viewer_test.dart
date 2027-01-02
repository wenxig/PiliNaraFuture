import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/gesture/mouse_interactive_viewer.dart';

void main() {
  for (final reduced in [false, true]) {
    testWidgets(
      'restore from the current pose, interrupt and release when reduced=$reduced',
      (tester) async {
        final childKey = GlobalKey();
        final viewerKey = GlobalKey<MouseInteractiveViewerState>();
        final controller = TransformationController(
          Matrix4.identity()..scaleByDouble(2, 2, 2, 1),
        );
        final recognizer = ScaleGestureRecognizer();
        addTearDown(controller.dispose);
        addTearDown(recognizer.dispose);
        int builds = 0;
        final viewer = MouseInteractiveViewer(
          key: viewerKey,
          childKey: childKey,
          transformationController: controller,
          scaleGestureRecognizer: recognizer,
          rotateEnabled: true,
          onPointerDown: (_) {},
          onPanStart: (_) {},
          onPanUpdate: (_) {},
          onPanEnd: (_) {},
          onScaleUpdate: (_) {},
          child: Builder(
            key: childKey,
            builder: (_) {
              builds++;
              return const SizedBox.expand();
            },
          ),
        );
        Future<void> show(bool disabled) => tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(disableAnimations: disabled),
            child: viewer,
          ),
        );
        await show(reduced);
        double scale() => controller.value.getMaxScaleOnAxis();
        viewerKey.currentState!.restore();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 45));
        expect(scale(), reduced ? equals(1) : inExclusiveRange(1, 2));
        final pose = controller.value.clone();
        // The decoder surface and the mask share this transformation matrix.
        recognizer.onStart!(
          ScaleStartDetails(
            pointerCount: 2,
            focalPoint: const Offset(400, 300),
          ),
        );
        await tester.pump(const Duration(seconds: 1));
        expect(controller.value, pose);
        recognizer.onUpdate!(
          ScaleUpdateDetails(
            pointerCount: 2,
            rotation: 1.55,
            focalPoint: const Offset(400, 300),
          ),
        );
        recognizer.onEnd!(ScaleEndDetails());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 55));
        final quarter = controller.value.clone();
        viewerKey.currentState!.restore();
        if (!reduced) {
          expect(
            controller.value.storage[0],
            closeTo(quarter.storage[0], .0001),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 24));
          await show(true);
        }
        await tester.pumpAndSettle();
        expect(controller.value, Matrix4.identity());
        expect(builds, 1);
        await show(false);
        controller.value = Matrix4.identity()..scaleByDouble(2, 2, 2, 1);
        viewerKey.currentState!.restore();
        await tester.pump();
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 1));
        expect(recognizer.onStart, isNull);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('forwards pointer move up and cancel callbacks', (tester) async {
    final childKey = GlobalKey();
    final transformationController = TransformationController();
    final scaleGestureRecognizer = ScaleGestureRecognizer();
    int moveCount = 0;
    int upCount = 0;
    int cancelCount = 0;

    await tester.pumpWidget(
      MaterialApp(
        home: SizedBox(
          width: 200,
          height: 200,
          child: MouseInteractiveViewer(
            pointerSignalFallback: (_) {},
            onPointerDown: (_) {},
            onPointerMove: (_) => moveCount += 1,
            onPointerUp: (_) => upCount += 1,
            onPointerCancel: (_) => cancelCount += 1,
            onPanStart: (_) {},
            onPanUpdate: (_) {},
            onPanEnd: (_) {},
            onScaleUpdate: (_) {},
            transformationController: transformationController,
            childKey: childKey,
            scaleGestureRecognizer: scaleGestureRecognizer,
            child: SizedBox(key: childKey, width: 100, height: 100),
          ),
        ),
      ),
    );

    final gesture = await tester.startGesture(
      const Offset(50, 50),
      kind: PointerDeviceKind.touch,
    );
    await gesture.moveBy(const Offset(5, 0));
    await gesture.up();

    expect(moveCount, greaterThanOrEqualTo(1));
    expect(upCount, 1);

    final cancelledGesture = await tester.startGesture(
      const Offset(50, 50),
      kind: PointerDeviceKind.touch,
      pointer: 2,
    );
    await cancelledGesture.cancel();

    expect(cancelCount, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    scaleGestureRecognizer.dispose();
    transformationController.dispose();
  });
}
