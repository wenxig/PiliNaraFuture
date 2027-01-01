import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/presentation/control_plane.dart';

void main() {
  final initial = FullscreenLayout.defaults(isMobile: true);
  final free = initial.placement.configure(enabled: true);
  ControlPlane screen(
    ControlPlacement placement, [
    Size size = const Size(840, 390),
  ]) => ControlPlane(size, initial.withPlacement(placement));

  test(
    'each axis snaps separately with hysteresis and an exact saved centre',
    () {
      final canvas = screen(free);
      PlacementPreview move(Offset delta, [PlacementPreview? held]) =>
          canvas.preview(
            .like,
            const Offset(420, 195) + delta,
            snap: true,
            previous: held,
          )!;
      final a = move(const Offset(7, 4));
      expect(a.frame.center, const Offset(420, 195));
      expect(a.vertical?.line, 420);
      expect(a.horizontal?.line, 195);
      expect(canvas.position(a.frame.center), (x: .5, y: .5));
      final b = move(const Offset(12, -21), a);
      expect(b.frame.center, const Offset(420, 174));
      expect(b.horizontal, isNull);
      final c = move(const Offset(16, -12), b);
      expect(c.frame.center, const Offset(436, 183));
      expect(c.vertical, isNull);
      final loose = canvas.preview(
        .like,
        const Offset(426, 199),
        snap: false,
        previous: a,
      )!;
      expect(loose.frame.center, const Offset(426, 199));
      expect(loose.horizontal, isNull);
      expect(loose.vertical, isNull);
    },
  );

  test('aligns the centres and edges of unequal controls, avoids overlaps, and replays the preview', () {
    final layout = free.place(.qa, (x: .5, y: .5));
    final plane = screen(layout);
    final target = plane.frames[PlayerLayoutControl.qa]!;
    final aligned = plane.preview(.coin, const Offset(425, 131), snap: true)!;
    expect(aligned.vertical?.line, target.center.dx);
    final left = plane.preview(
      .coin,
      Offset(target.left + 21, 135),
      snap: true,
    )!;
    expect(left.frame.left, closeTo(target.left, .001));
    expect(left.vertical?.line, target.left);
    final bumped = plane.preview(.coin, target.center, snap: true)!;
    expect(bumped.frame.overlaps(target), isFalse);
    final applied = screen(
      layout.place(.coin, plane.position(bumped.frame.center)),
    );
    expect(
      (applied.frames[PlayerLayoutControl.coin]!.center - bumped.frame.center)
          .distance,
      lessThan(.001),
    );
    expect(plane.preview(.qa, target.center, snap: true)!.frame, target);
  });

  test(
    'a corner occupied by a button only leaves the attainable guide active',
    () {
      final canvas = screen(free.place(.lock, (x: .1, y: .3)));
      final p = canvas.preview(.coin, const Offset(0, 0), snap: true)!;
      expect(p.frame.left, canvas.area.left);
      expect(p.frame.top, greaterThan(canvas.area.top));
      expect(p.horizontal, isNull);
      expect(p.vertical?.line, canvas.area.left);
    },
  );

  test('clamps both axes, protects fixed rails and uses the same fractions after rotation', () {
    final placed = free.place(.speed, (x: .5, y: .5)).place(.lock, (
      x: .28,
      y: .3,
    ));
    for (final size in [
      const Size(390, 844),
      const Size(844, 390),
      const Size(1440, 900),
    ]) {
      final canvas = screen(placed, size);
      expect(
        canvas.frames[PlayerLayoutControl.speed]?.center,
        size.center(Offset.zero),
      );
      final preview = canvas.preview(
        .coin,
        const Offset(-1e7, -1e7),
        snap: true,
      )!;
      expect(preview.frame.topLeft, canvas.area.topLeft);
      expect(preview.horizontal!.line, canvas.area.top);
      expect(preview.vertical!.line, canvas.area.left);
      expect(preview.frame.top, greaterThan(80));
      expect(size.height - preview.frame.bottom, greaterThan(80));
    }
  });

  test(
    'dense or corrupted profiles stay reachable even on compact split screens',
    () {
      final random = Random(76);
      for (final size in [
        const Size(320, 480),
        const Size(640, 360),
        const Size(100, 50),
        const Size(1920, 1080),
        const Size(300, 170),
        const Size(1000, 1),
      ]) {
        for (var trial = 0; trial < 8; trial++) {
          var placed = free;
          for (final item in PlayerLayoutControl.values) {
            placed = placed.place(
              item,
              trial == 0
                  ? (x: .5, y: .5)
                  : (x: random.nextDouble(), y: random.nextDouble()),
            );
          }
          final canvas = screen(placed, size);
          expect(canvas.frames.length, placed.positions.length);
          final frames = canvas.frames.values.toList();
          for (var i = 0; i < frames.length; i++) {
            final rect = frames[i];
            expect(rect.isEmpty, isFalse);
            expect(canvas.area.inflate(.001).contains(rect.topLeft), isTrue);
            expect(
              canvas.area.inflate(.001).contains(rect.bottomRight),
              isTrue,
            );
            expect(frames.skip(i + 1).any(rect.overlaps), isFalse);
          }
        }
      }
    },
  );
}
