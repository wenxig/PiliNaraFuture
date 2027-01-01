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

  test('page-local duplicates never evict a distinct style to fit', () {
    final a = _style('a'), b = _style('b'), c = _style('c'), d = _style('d');
    final order = [a, b, b, c, b, b, d];
    final styles = order.toSet();
    LabelPacking fit(int budget) => LabelPacking.fit(
      {for (final style in styles) style: row(style, 1900, 480)},
      order: _order(order),
      scale: 1,
      stroke: 0,
      budget: budget,
    );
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
    final fit = LabelPacking.fit(
      rows,
      order: _order(rows.keys),
      scale: 2,
      stroke: 2,
      budget: 16 << 20,
    );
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
