import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/plugin/pl_player/models/two_finger_tap_arbiter.dart';

void main() {
  const window = Duration(milliseconds: 40);

  void tapTest(
    String name,
    void Function(FakeAsync, TwoFingerTapArbiter, int Function()) run,
  ) {
    test(name, () {
      fakeAsync((time) {
        var pauses = 0;
        final start = DateTime.utc(2026);
        final arbiter = TwoFingerTapArbiter(
          doubleTapWindow: window,
          onSingleTapPause: () => pauses++,
          now: () => start.add(time.elapsed),
        );
        addTearDown(arbiter.dispose);
        run(time, arbiter, () => pauses);
      });
    });
  }

  group('TwoFingerTapArbiter', () {
    tapTest('双指双击未启用时两指轻点立即暂停', (time, arbiter, pauses) {
      arbiter.onTwoFingerTap(doubleTapDanmakuEnabled: false);
      expect(pauses(), 1);
    });

    tapTest('双指双击启用时单次两指轻点在窗口结束后暂停', (time, arbiter, pauses) {
      arbiter.onTwoFingerTap(doubleTapDanmakuEnabled: true);
      expect(pauses(), 0);
      expect(arbiter.isAwaitingSecondTap, isTrue);

      time.elapse(const Duration(milliseconds: 39));
      expect(pauses(), 0);
      time.elapse(const Duration(milliseconds: 1));
      expect(pauses(), 1);
      expect(arbiter.isAwaitingSecondTap, isFalse);
    });

    tapTest('双指双击不触发暂停', (time, arbiter, pauses) {
      arbiter
        ..onTwoFingerTap(doubleTapDanmakuEnabled: true)
        ..onTouchDown()
        ..onTouchDown()
        ..onTwoFingerTap(doubleTapDanmakuEnabled: true)
        ..onTouchesReleased();
      expect(pauses(), 0);

      time.elapse(window + const Duration(milliseconds: 30));
      expect(pauses(), 0);
    });

    tapTest('第二次轻点跨越判定窗口仍不算暂停', (time, arbiter, pauses) {
      arbiter
        ..onTwoFingerTap(doubleTapDanmakuEnabled: true)
        ..onTouchDown();
      time.elapse(window + const Duration(milliseconds: 20));
      // 窗口已过，但触点尚未抬起，不能提前暂停
      expect(pauses(), 0);

      arbiter
        ..onTwoFingerTap(doubleTapDanmakuEnabled: true)
        ..onTouchesReleased();
      time.elapse(const Duration(milliseconds: 20));
      expect(pauses(), 0);
    });

    tapTest('窗口内的其他触摸结束后仍按窗口剩余时间触发暂停', (time, arbiter, pauses) {
      arbiter
        ..onTwoFingerTap(doubleTapDanmakuEnabled: true)
        ..onTouchDown();
      time.elapse(const Duration(milliseconds: 25));
      arbiter.onTouchesReleased();
      expect(pauses(), 0);

      time.elapse(const Duration(milliseconds: 14));
      expect(pauses(), 0);
      time.elapse(const Duration(milliseconds: 1));
      expect(pauses(), 1);
    });

    tapTest('上游判定双指双击后取消待触发暂停', (time, arbiter, pauses) {
      arbiter
        ..onTwoFingerTap(doubleTapDanmakuEnabled: true)
        ..cancelPendingPause();
      time.elapse(window + const Duration(milliseconds: 30));
      expect(pauses(), 0);
    });
  });
}
