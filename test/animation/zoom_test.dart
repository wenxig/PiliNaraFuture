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
      );
      await t.tapAt(const Offset(10, 10));
      double scale() =>
          t.widget<Transform>(find.byType(Transform)).transform[0];
      tap.onDoubleTap!();
      await t.pump();
      await t.pump(const Duration(milliseconds: 60));
      final up = scale();
      expect(up, reduced ? 3 : inExclusiveRange(1, 3));
      tap.onDoubleTap!();
      await t.pump();
      expect(scale(), reduced ? 1 : up);
      await t.pump(const Duration(milliseconds: 60));
      final down = scale();
      expect(down, lessThan(up));
      tap.onDoubleTap!();
      await t.pump();
      expect(scale(), reduced ? 3 : down);
      await t.pump(const Duration(milliseconds: 240));
      expect(scale(), 3);
    });
  }
}
