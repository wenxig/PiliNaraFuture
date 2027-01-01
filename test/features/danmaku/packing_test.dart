import 'dart:ui';

import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/rendering/labels.dart';
import 'package:pilinarafuture/features/danmaku/rendering/packing.dart';
import 'package:pilinarafuture/features/danmaku/rendering/preloader.dart';
import 'package:pilinarafuture/features/danmaku/rendering/timeline.dart';

LabelOrder _order(Iterable<LabelStyle> styles) {
  final order = LabelOrder();
  for (final style in styles) {
    order.add(style);
  }
  return order;
}

LabelStyle _style(String text) =>
    (text: text, color: 0xffffff, scale: 1.0, colorful: false);

void main() {
  const options = DanmakuOption();
  late LabelCache labels;
  setUp(() => labels = LabelCache(options));
  tearDown(() => labels.dispose());

  LabelRow row(LabelStyle style, double width, double height) => (
    layout: labels.resolve(style),
    bounds: Rect.fromLTWH(0, 0, width, height),
  );

  Paragraph paragraph() =>
      (ParagraphBuilder(ParagraphStyle())..addText('a')).build()
        ..layout(const ParagraphConstraints(width: 50));

  test('completed columns transfer ownership and release exactly once', () {
    final parts = List.generate(8, (_) => paragraph());
    final columns = [
      for (var i = 0; i < parts.length; i += 2)
        LabelLayout(parts[i], parts[i + 1], 1),
    ];
    labels.retire(columns);
    expect(columns, isEmpty);
    expect(labels.retired, 4);
    var left = 2;
    labels.releaseRetired(pause: () => --left == 0);
    expect(labels.retired, 2);
    expect(parts.map((p) => p.debugDisposed), [
      true,
      true,
      true,
      true,
      false,
      false,
      false,
      false,
    ]);
    labels.dispose();
    expect(labels.retired, 0);
    expect(parts.every((p) => p.debugDisposed), isTrue);
  });

  test('retirement bounds both count and estimated bytes across seeks', () {
    final parts = List.generate(LabelCache.maxRetired + 1, (_) => paragraph());
    labels.retire([for (final p in parts) LabelLayout(p, null, 1)]);
    expect(labels.retired, LabelCache.maxRetired);
    expect(parts.last.debugDisposed, isTrue);
    labels.releaseRetired();
    expect(parts.every((p) => p.debugDisposed), isTrue);
    final first = paragraph(), second = paragraph(), third = paragraph();
    // Simulate large columns without allocating megabytes of font data.
    const half = LabelCache.budget ~/ 64;
    labels.retire([
      LabelLayout(first, null, half),
      LabelLayout(second, null, half),
    ]);
    expect(labels.retired, 1);
    expect(second.debugDisposed, isTrue);
    labels.releaseRetired();
    expect(first.debugDisposed, isTrue);
    labels.retire([LabelLayout(third, null, half)]);
    expect(labels.retired, 1);
    expect(third.debugDisposed, isFalse);
  });

  test('burst budget follows refresh rate, with bounded fallbacks', () {
    expect(
      [
        60.0,
        90.0,
        120.0,
        double.nan,
        0.0,
        12.0,
        1000.0,
      ].map(TextPreloader.burstBudgetUs),
      [6000, 4000, 3000, 6000, 6000, 6500, 1200],
    );
  });

  test(
    'an empty display lends time to a burst without taking half a frame',
    () {
      expect(
        [
          60.0,
          90.0,
          120.0,
          double.nan,
          0.0,
          12.0,
          1000.0,
        ].map((hz) => TextPreloader.burstBudgetUs(hz, idle: true)),
        [8000, 5333, 4000, 8000, 8000, 8000, 1200],
      );
    },
  );

  test('preparation and layout trials share one ordered list of labels', () {
    final order = LabelOrder();
    final a = _style('same'), b = _style('other');
    expect([a, a, b, b, a].map(order.add).toList(), [
      true,
      false,
      true,
      false,
      false,
    ]);
    expect(order.length, 5);
    expect(order.styles, [a, b]);
    order.clear();
    expect(order.length, 0);
    expect(order.styles, isEmpty);
    expect(order.add(b), isTrue);
    expect(order.styles, [b]);
  });

  test(
    'pausing after every chunk leaves no partial or mixed-density pages',
    () {
      final styles = [for (var i = 0; i < 650; i++) _style('s$i')];
      final order = _order([...styles, ...styles.reversed, ...styles]);
      final rows = {
        for (final (i, style) in styles.indexed)
          style: row(style, i % 23 == 0 ? 1490 : 90 + i % 150.0, 25 + i % 3.0),
      };
      for (final budget in [2, 24, 64, 96]) {
        LabelPackingTask task() => LabelPackingTask(
          rows,
          order: order,
          scale: 2.625,
          stroke: 1.75,
          budget: budget << 20,
          incremental: true,
        );
        final scheduled = task();
        final expected = task().finish();
        var pauses = 0;
        LabelPacking? result;
        do {
          result = scheduled.run(
            pause: () {
              pauses++;
              return true;
            },
          );
        } while (result == null && pauses < 100);
        expect(pauses, inInclusiveRange(4, 99));
        expect(result!.scale, expected.scale);
        expect(result.bytes, expected.bytes);
        expect(
          result.pages.map((p) => p.cells),
          expected.pages.map((p) => p.cells),
        );
        expect(scheduled.finish(), same(result));
      }
    },
  );

  test('visible text can finish immediately from any intermediate trial', () {
    final styles = [for (var i = 0; i < 320; i++) _style('w$i')];
    final order = _order([...styles, ...styles]);
    final rows = {for (final label in styles) label: row(label, 900, 20)};
    LabelPackingTask task() => LabelPackingTask(
      rows,
      order: order,
      scale: 2,
      stroke: 1.5,
      budget: 64 << 20,
    );
    final reference = task().finish();
    for (var stop = 0; stop < 24; stop++) {
      final job = task();
      for (var i = 0; i < stop; i++) {
        if (job.run(pause: () => true) != null) break;
      }
      final result = job.finish();
      expect(
        result.pages.map((p) => p.cells),
        reference.pages.map((p) => p.cells),
      );
      expect(result.bytes, reference.bytes);
    }
  });

  test('lookahead grows pages before dropping copies or resolution', () {
    final styles = List.generate(6, (i) => _style('row $i'));
    final order = _order([
      for (final i in [0, 1, 2, 1, 3, 1, 4, 1, 5, 1]) styles[i],
    ]);
    final job = LabelPackingTask(
      {for (final style in styles) style: row(style, 1900, 110)},
      order: order,
      scale: 1,
      stroke: 0,
      budget: 6 << 20,
      incremental: true,
    );
    LabelPacking? packed;
    while (packed == null) {
      packed = job.run(pause: () => true);
    }
    expect(packed.scale, 1);
    expect(packed.bytes, lessThanOrEqualTo(6 << 20));
    expect(
      packed.pages.map((p) => p.cells.map((c) => styles.indexOf(c.style))),
      [
        [0, 1, 2, 3],
        [4, 1, 5],
      ],
    );
    expect(
      packed.pages.map((p) => p.height),
      everyElement(lessThanOrEqualTo(512)),
    );
  });

  test('page-local duplicates never evict a distinct style to fit', () {
    final a = _style('a'), b = _style('b'), c = _style('c'), d = _style('d');
    final order = [a, b, b, c, b, b, d];
    final styles = order.toSet();
    LabelPacking fit(int budget) => LabelPackingTask(
      {for (final style in styles) style: row(style, 1900, 480)},
      order: _order(order),
      scale: 1,
      stroke: 0,
      budget: budget,
    ).finish();
    final spare = fit(24 << 20);
    expect(spare.pages.map((p) => p.cells.map((c) => c.style)), [
      [a, b],
      [c, b],
      [d],
    ]);
    final tight = fit(16 << 20);
    expect(tight.bytes, lessThanOrEqualTo(16 << 20));
    expect(
      tight.pages.expand((p) => p.cells).map((c) => c.style),
      styles.toList(),
    );
  });

  test('only extra long lines use a lower density, never crop a line', () {
    final short = _style('short'), wide = _style('wide'), huge = _style('huge');
    final rows = {
      short: row(short, 100, 25),
      wide: row(wide, 1500, 25),
      huge: row(huge, 2500, 25),
    };
    final fit = LabelPackingTask(
      rows,
      order: _order(rows.keys),
      scale: 2,
      stroke: 2,
      budget: 16 << 20,
    ).finish();
    final cells = fit.pages.expand((p) => p.cells);
    expect(cells.map((c) => c.style), [short, wide]);
    expect(cells.first.scale, 2);
    expect(cells.last.scale, inInclusiveRange(1, 1.375));
    for (final c in cells) {
      final occupied = (c.source.bounds.width + 2 * c.padding) * c.scale;
      expect(c.destination.width, greaterThanOrEqualTo(occupied));
      expect(c.destination.right, lessThanOrEqualTo(2048));
    }
  });
}
