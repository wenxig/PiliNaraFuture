import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/segments/domain/timeline.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_model.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';

SegmentModel _row(int start, int end, [SkipType mode = SkipType.skipOnce]) =>
    SegmentModel(
      uuid: '$start-$end',
      segmentType: SegmentType.sponsor,
      segment: (start, end),
      skipType: mode,
    );

SkipDecision? _advance(
  SkipTimeline timeline,
  int position, {
  bool allowSeek = false,
}) => timeline.advance(
  position,
  durationMs: 1000000,
  speed: 1,
  allowSeek: allowSeek,
);

void main() {
  test('a reverse-ordered chain merges without sorting the display list or crossing a gap', () {
    final rows = [for (var i = 5000; i > 0; i--) _row(i * 10, (i + 1) * 10)];
    final first = rows.last;
    rows.addAll([
      _row(50011, 60000),
      _row(100, 99999, SkipType.showOnly),
      _row(30000, 30000),
      first,
    ]);
    final timeline = SkipTimeline()..replace(rows);
    final action = _advance(timeline, 10)! as SkipAhead;
    expect(action.merged, hasLength(5000));
    expect(action.trigger, same(first));
    expect(action.targetMs, 50010);
    expect(rows.first.segment, (50000, 50010));
    expect(rows[5000].hasSkipped, isFalse);
    expect(rows[5002].hasSkipped, isFalse);
    expect(_advance(timeline, 300, allowSeek: true), isNull);
    expect(_advance(timeline, 50012), isA<SkipAhead>());
  });

  test('a failed attempt becomes eligible on re-entry and a stale failure cannot undo the next seek', () {
    final row = _row(1000, 2500);
    final next = _row(2500, 3500);
    final timeline = SkipTimeline()..replace([row, next]);
    final first = _advance(timeline, 1005)! as SkipAhead;
    expect(row.hasSkipped, isTrue);
    timeline.failed(first.merged);
    expect([row.hasSkipped, next.hasSkipped], [false, false]);
    expect(_advance(timeline, 1010, allowSeek: true), isNull);
    _advance(timeline, 900);
    final second = _advance(timeline, 1005)! as SkipAhead;
    timeline.failed(first.merged);
    expect([row.hasSkipped, next.hasSkipped], [true, true]);
    _advance(timeline, 3500);
    timeline.failed(second.merged);
    expect(row.hasSkipped, isTrue);
  });

  test('startup, zero-length labels and a 100 millisecond gap use the original boundary rule', () {
    final timeline = SkipTimeline()
      ..replace([
        _row(2100, 4500),
        _row(10, 10),
        _row(1100, 2000),
        _row(15, 1001),
        _row(0, 200, SkipType.showOnly),
      ]);
    final shown = <SegmentModel>[];
    expect(timeline.initialPosition(0, shown.add), const Duration(seconds: 2));
    expect(shown.map((item) => item.segment), [(15, 1001), (1100, 2000)]);
    timeline.reset();
    expect(timeline.initialPosition(0, shown.add), isNull);
  });

  test('a manual prompt can be shown again after a backwards seek or a listener reset', () {
    final row = _row(5000, 6000, SkipType.skipManually);
    final timeline = SkipTimeline()..replace([row]);
    expect(_advance(timeline, 5100), isA<PromptSkip>());
    expect(_advance(timeline, 5150), isNull);
    _advance(timeline, 4990);
    expect(_advance(timeline, 5010), isA<PromptSkip>());
    timeline
      ..reset()
      ..replace([row]);
    expect(_advance(timeline, 5020), isA<PromptSkip>());
  });
}
