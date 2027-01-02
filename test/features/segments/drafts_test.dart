import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/segments/application/drafts.dart';
import 'package:pilinarafuture/features/segments/application/preview.dart';
import 'package:pilinarafuture/models/common/sponsor_block/action_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/post_segment_model.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';

void main() {
  test('changing category applies marker, group and full-video rules in one update', () {
    final item = PostSegmentModel.initial(20).edit(times: (start: 3, end: 20));
    final marker = item.edit(type: .poi_highlight);
    expect(marker.actionType, ActionType.poi);
    expect(marker.segment, (start: 3, end: 3));
    final whole = marker.edit(type: .aigc, sub: SegmentSubCategory.aigc_script);
    expect(whole.wireCategory, 'aigc_script');
    expect(whole.segment, (start: 0, end: 0));
    final outro = whole.edit(type: .outro);
    expect(outro.subCategory, isNull);
    expect(outro.actionType, ActionType.skip);
    expect(item.segment, (start: 3, end: 20));
  });
  test('pending posts are isolated by part, survive failures and remove only unchanged submitted rows', () async {
    final requests = <List<PostSegmentModel>>[];
    final targets = <SegmentTarget>[];
    final responses = <Completer<LoadingState<List<SegmentItemModel>>>>[];
    final book = SegmentDrafts(({
      required bvid,
      required cid,
      required videoDuration,
      required segments,
    }) {
      requests.add(segments);
      targets.add((bvid: bvid, cid: cid));
      responses.add(Completer<LoadingState<List<SegmentItemModel>>>());
      return responses.last.future;
    });
    const first = (bvid: 'a', cid: 12);
    final initial = book.edit(first, 10)..add(20);
    final old = initial.rows.first;
    final request = initial.submit(40);
    expect(initial.posting, isTrue);
    expect(await initial.submit(40), isNull);
    final other = book.edit((bvid: 'a', cid: 13), 11);
    final sibling = book.edit((bvid: 'b', cid: 12), 7);
    initial
      ..change(old, old.edit(type: .outro))
      ..add(35);
    expect(requests.single.first.category, SegmentType.sponsor);
    expect(() => requests.single.clear(), throwsUnsupportedError);
    responses.first.complete(const Success([]));
    await request;
    expect(initial.rows.map((r) => r.segment.end), [35, 20]);
    expect(initial.rows.last.category, SegmentType.outro);
    expect(initial.posting, isFalse);
    expect(other.rows.single.segment.end, 11);
    expect(sibling.rows.single.segment.end, 7);
    expect(book.edit(first, 3), same(initial));
    final failed = initial.submit(40);
    responses[1].complete(const Failure(null));
    await failed;
    expect(initial.rows, hasLength(2));
    final retry = initial.submit(40);
    responses.last.complete(const Success([]));
    await retry;
    expect(initial.rows, isEmpty);
    expect(targets, [first, first, first]);
  });
  test(
    'restarting preview or losing its media cannot seek from an old callback',
    () async {
      final positions = StreamController<Duration>.broadcast(sync: true);
      addTearDown(positions.close);
      final targets = <int>[];
      final gate = Completer<void>();
      var current = true;
      var plays = 0;
      final preview = SegmentPreview(
        current: () => current,
        positions: positions.stream,
        seek: (position) async {
          targets.add(position.inMilliseconds);
          if (targets.length == 1) await gate.future;
        },
        playIfPaused: () async {
          plays++;
        },
      );
      addTearDown(preview.close);
      final old = preview.play((start: 5, end: 13));
      await preview.play((start: 2.5, end: 8.1));
      gate.complete();
      await old;
      expect(plays, 1);
      positions
        ..add(const Duration(seconds: 2))
        ..add(const Duration(milliseconds: 2500))
        ..add(const Duration(seconds: 6));
      expect(targets, [3000, 500, 8100]);
      expect(positions.hasListener, isFalse);
      await preview.play((start: 3, end: 12));
      current = false;
      positions.add(const Duration(seconds: 3));
      expect(positions.hasListener, isFalse);
      current = true;
      await preview.play((start: 4, end: 9));
      preview.close();
      positions.add(const Duration(seconds: 4));
      expect(targets, [3000, 500, 8100, 1000, 2000]);
      expect(positions.hasListener, isFalse);
    },
  );
}
