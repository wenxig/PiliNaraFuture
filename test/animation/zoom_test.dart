import 'package:pilinarafuture/common/widgets/gesture/horizontal_drag_gesture_recognizer.dart'
    show touchSlopH;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/viewer.dart';
import 'package:flutter/gestures.dart';
import 'package:pilinarafuture/common/widgets/gesture/image_horizontal_drag_gesture_recognizer.dart';

void main() {
  setUpAll(() {
    touchSlopH = kTouchSlop;
  });
  for (final reduced in [false, true]) {
    testWidgets('interrupt zoom reduced=$reduced', (t) async {
      final tap = DoubleTapGestureRecognizer();
      final drag = ImageHorizontalDragGestureRecognizer();
      addTearDown(tap.dispose);
      addTearDown(drag.dispose);
      await t.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: Listener(
            onPointerDown: tap.addPointer,
            child: Viewer(
              minScale: 1,
              maxScale: 5,
              containerSize: const Size(800, 600),
              childSize: const Size(800, 600),
              onDragStart: null,
              onDragUpdate: null,
              onDragEnd: null,
              doubleTapGestureRecognizer: tap,
              horizontalDragGestureRecognizer: drag,
              onChangePage: null,
              child: const SizedBox.expand(),
            ),
          ),
        ),
      );
      double scale() =>
          t.widget<Transform>(find.byType(Transform)).transform[0];
      Future<double> doubleTap() async {
        const corner = Offset(10, 10);
        await t.tapAt(corner);
        await t.pump(const Duration(milliseconds: 50));
        final before = scale();
        await t.tapAt(corner);
        await t.pump();
        if (!reduced) expect(scale(), before);
        return before;
      }

      await doubleTap();
      await t.pump(const Duration(milliseconds: 30));
      expect(scale(), reduced ? 3 : inExclusiveRange(1, 3));
      final up = await doubleTap();
      await t.pump(const Duration(milliseconds: 30));
      expect(scale(), lessThan(up));
      await doubleTap();
      await t.pump(const Duration(milliseconds: 240));
      expect(scale(), 3);
    });
  }
}
