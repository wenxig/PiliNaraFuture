import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/playback/volume.dart';

void main() {
  late PlaybackVolume volume;
  final saved = <double>[];
  setUp(() {
    saved.clear();
    volume = PlaybackVolume(.5);
  });
  tearDown(() => volume.close());
  void input(double value, {bool show = true}) {
    volume.change(value, show: show, save: () => saved.add(value));
  }

  testWidgets('a drag resists hardware echoes and saves its final value once', (
    tester,
  ) async {
    input(.2);
    await tester.pump(const Duration(milliseconds: 170));
    input(.3);
    volume.hardware(.23, show: true);
    expect(volume.level.peek(), .3);
    await tester.pump(const Duration(milliseconds: 170));
    expect(saved, isEmpty);
    expect(volume.visible.peek(), isTrue);
    await tester.pump(const Duration(milliseconds: 30));
    expect(saved, [.3]);
    expect(volume.visible.peek(), isFalse);
    volume.hardware(.25, show: true);
    expect(volume.level.peek(), .25);
    await tester.pump(const Duration(milliseconds: 799));
    expect(volume.visible.peek(), isTrue);
    await tester.pump(const Duration(milliseconds: 1));
    expect(volume.visible.peek(), isFalse);
  });
  testWidgets(
    'quiet input does not dismiss a hardware hint or postpone its own write',
    (tester) async {
      volume.hardware(.3, show: true);
      input(.45, show: false);
      await tester.pump(const Duration(milliseconds: 200));
      expect(saved, [.45]);
      expect(volume.visible.peek(), isTrue);
      await tester.pump(const Duration(milliseconds: 600));
      expect(volume.visible.peek(), isFalse);
    },
  );
  testWidgets('another surface supersedes a pending write', (tester) async {
    input(.43);
    expect(volume.synchronize(.77), isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(saved, isEmpty);
    expect(volume.level.peek(), .77);
  });
  testWidgets(
    'an interruption cannot persist its temporary gain or lose an earlier edit',
    (tester) async {
      input(.8);
      expect(volume.duck(true), isTrue);
      expect(volume.duck(true), isFalse);
      expect(volume.level.peek(), .4);
      input(.1);
      await tester.pump(const Duration(seconds: 1));
      expect(saved, [.8]);
      expect(volume.duck(false), isTrue);
      expect(volume.level.peek(), .8);
      expect(volume.duck(false), isFalse);
    },
  );
  testWidgets(
    'rapid mode changes, later input and disposal invalidate hardware reads',
    (tester) async {
      input(.8);
      volume.duck(true);
      final one = volume.switchMode();
      expect(volume.level.peek(), .8);
      expect(saved, [.8]);
      final two = volume.switchMode();
      expect(one(), isFalse);
      expect(two(), isTrue);
      input(.6);
      expect(two(), isFalse);
      final three = volume.switchMode();
      volume.close();
      expect(three(), isFalse);
      expect(saved, [.8, .6]);
    },
  );
  testWidgets(
    'the last release saves immediately, ignores obsolete callbacks and cancels both timers',
    (tester) async {
      input(.9);
      volume
        ..close()
        ..close();
      input(.7);
      volume.hardware(.2, show: true);
      expect(volume.synchronize(1), isFalse);
      expect(volume.visible.peek(), isFalse);
      expect(volume.level.peek(), .9);
      expect(saved, [.9]);
    },
  );
}
