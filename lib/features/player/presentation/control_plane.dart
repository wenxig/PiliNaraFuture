import 'dart:math' as math;
import 'dart:ui';

import 'package:pilinarafuture/features/player/domain/layout.dart';

/// A visible line may represent the centre or an edge of the moving control.
typedef AxisGuide = ({double center, double line});

typedef PlacementPreview = ({
  Rect frame,
  AxisGuide? horizontal,
  AxisGuide? vertical,
});

/// Shared by the editor and the player. Keep playback's fixed header,
/// seek bar, transport buttons, side handle and docked side controls clear.
/// Coordinates are physical screen fractions; RTL only affects row order.
final class ControlPlane {
  ControlPlane._(this.size, this.area, this.scale, this._sides, this.frames);

  final Size size;
  final Rect area;
  final double scale;
  final List<Rect> _sides;
  final Map<PlayerLayoutControl, Rect> frames;

  static const _gap = 5.0;
  static const _enter = 8.0;
  static const _leave = 14.0;

  factory ControlPlane(Size size, FullscreenLayout layout) {
    assert(size.isFinite && !size.isEmpty);
    final side = math.min(34.0, size.width * .1);
    final band = math.min(104.0, size.height * .31);
    final area = Rect.fromLTRB(
      side,
      band,
      size.width - side,
      size.height - band,
    );
    final sides = <Rect>[];
    for (final region in [PlayerLayoutRegion.left, PlayerLayoutRegion.right]) {
      final count = layout.items(region).where(layout.docked).length;
      if (count == 0) continue;
      final height = math.min(area.height * .75, 54.0 * count - 12);
      final x = region == .left ? side : size.width - side;
      sides.add(
        Rect.fromCenter(
          center: Offset(x, size.height / 2),
          width: math.min(90, area.width * .33),
          height: height,
        ),
      );
    }
    // A rotated or shrunken window can bring saved positions together.
    // Repack for this viewport only. The saved locations remain untouched.
    var scale = math.min(1.0, math.min(area.width / 120, area.height / 48));
    final entries = layout.placement.enabled
        ? layout.placement.positions
        : const <PlayerLayoutControl, ControlPosition>{};
    for (var pass = 0; pass < 10; pass++) {
      final frames = <PlayerLayoutControl, Rect>{};
      final result = ControlPlane._(size, area, scale, sides, frames);
      final occupied = [...sides];
      for (final MapEntry(:key, :value) in entries.entries) {
        final center = Offset(value.x * size.width, value.y * size.height);
        final frame = result._nearest(center, result.extent(key), occupied);
        if (frame == null) break;
        frames[key] = frame;
        occupied.add(frame);
      }
      if (frames.length == entries.length) {
        return ControlPlane._(
          size,
          area,
          scale,
          sides,
          Map.unmodifiable(frames),
        );
      }
      scale *= .85;
    }
    // A pathological window aspect ratio or a malformed file with every
    // item at the same spot still has a finite, non-overlapping fallback.
    final columns = math
        .sqrt(entries.length * area.width / area.height)
        .round()
        .clamp(1, entries.length);
    final rows = (entries.length / columns).ceil();
    final dx = area.width * .66 / columns;
    final dy = area.height / rows;
    final frames = <PlayerLayoutControl, Rect>{};
    final grid = ControlPlane._(
      size,
      area,
      math.min(scale, math.min(dx / 120, dy / 56)),
      sides,
      frames,
    );
    var index = 0;
    for (final item in entries.keys) {
      final center = Offset(
        area.left + area.width * .17 + (index % columns + .5) * dx,
        area.top + (index ~/ columns + .5) * dy,
      );
      final box = grid.extent(item);
      frames[item] = Rect.fromCenter(
        center: center,
        width: box.width,
        height: box.height,
      );
      index++;
    }
    return ControlPlane._(
      size,
      area,
      grid.scale,
      sides,
      Map.unmodifiable(frames),
    );
  }

  /// Reserved regions in front of which guide lines must stay hidden.
  Iterable<Rect> get obstacles => _sides.followedBy(frames.values);

  Size extent(PlayerLayoutControl control) => Size(
    switch (control) {
          .viewPoints => 112.0,
          .speed || .qa || .fit || .superResolution => 72.0,
          _ => 48.0,
        } *
        scale,
    48 * scale,
  );

  ControlPosition position(Offset center) =>
      (x: center.dx / size.width, y: center.dy / size.height);

  Rect _limits(Size extent) => Rect.fromLTRB(
    area.left + extent.width / 2,
    area.top + extent.height / 2,
    area.right - extent.width / 2,
    area.bottom - extent.height / 2,
  );

  Offset _bound(Offset point, Rect limits) => Offset(
    point.dx.clamp(limits.left, math.max(limits.left, limits.right)),
    point.dy.clamp(limits.top, math.max(limits.top, limits.bottom)),
  );

  Rect? _nearest(Offset point, Size extent, List<Rect> occupied) {
    final limits = _limits(extent);
    final center = _bound(point, limits);
    Rect at(Offset c) =>
        Rect.fromCenter(center: c, width: extent.width, height: extent.height);
    final gap = _gap * scale;
    bool free(Rect rect) {
      final padded = rect.inflate(gap * .9999);
      return !occupied.any(padded.overlaps);
    }

    final desired = at(center);
    if (free(desired)) return desired;
    // The closest valid centre is either on the viewport boundary or
    // immediately beside an obstacle along one or both axes.
    final xs = {center.dx, limits.left, limits.right};
    final ys = {center.dy, limits.top, limits.bottom};
    for (final obstacle in occupied) {
      final dx = extent.width / 2 + gap;
      final dy = extent.height / 2 + gap;
      if (obstacle.left - dx >= limits.left) xs.add(obstacle.left - dx);
      if (obstacle.right + dx <= limits.right) xs.add(obstacle.right + dx);
      if (obstacle.top - dy >= limits.top) ys.add(obstacle.top - dy);
      if (obstacle.bottom + dy <= limits.bottom) ys.add(obstacle.bottom + dy);
    }
    Rect? best;
    var distance = double.infinity;
    for (final x in xs) {
      for (final y in ys) {
        final delta =
            (x - center.dx) * (x - center.dx) +
            (y - center.dy) * (y - center.dy);
        if (delta >= distance) continue;
        final candidate = at(Offset(x, y));
        if (free(candidate)) {
          distance = delta;
          best = candidate;
        }
      }
    }
    return best;
  }

  AxisGuide? _guide(
    double coordinate,
    Iterable<AxisGuide> choices,
    AxisGuide? held,
  ) {
    if (held != null && (coordinate - held.center).abs() <= _leave) return held;
    var closest = _enter;
    AxisGuide? best;
    for (final guide in choices) {
      final delta = (coordinate - guide.center).abs();
      if (delta <= closest) {
        closest = delta;
        best = guide;
      }
    }
    return best;
  }

  /// Locks independently on each axis. A wider release radius prevents
  /// flicker when a finger trembles near the acquisition threshold.
  PlacementPreview? preview(
    PlayerLayoutControl item,
    Offset touch, {
    required bool snap,
    PlacementPreview? previous,
  }) {
    final box = extent(item);
    final limits = _limits(box);
    final cursor = _bound(touch, limits);
    final others = [
      for (final entry in frames.entries)
        if (entry.key != item) entry.value,
    ];
    AxisGuide? x, y;
    if (snap) {
      final center = size.center(Offset.zero);
      x = _guide(cursor.dx, [
        for (final r in others) ...[
          (center: r.left + box.width / 2, line: r.left),
          (center: r.right - box.width / 2, line: r.right),
          (center: r.center.dx, line: r.center.dx),
        ],
        (center: limits.left, line: area.left),
        (center: limits.right, line: area.right),
        (center: center.dx, line: center.dx),
      ], previous?.vertical);
      y = _guide(cursor.dy, [
        for (final r in others) ...[
          (center: r.top + box.height / 2, line: r.top),
          (center: r.bottom - box.height / 2, line: r.bottom),
          (center: r.center.dy, line: r.center.dy),
        ],
        (center: limits.top, line: area.top),
        (center: limits.bottom, line: area.bottom),
        (center: center.dy, line: center.dy),
      ], previous?.horizontal);
    }
    final frame = _nearest(
      Offset(x?.center ?? cursor.dx, y?.center ?? cursor.dy),
      box,
      [..._sides, ...others],
    );
    if (frame == null) return null;
    return (
      frame: frame,
      vertical: x != null && (frame.center.dx - x.center).abs() < .01
          ? x
          : null,
      horizontal: y != null && (frame.center.dy - y.center).abs() < .01
          ? y
          : null,
    );
  }
}
