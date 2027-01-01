import 'dart:collection';
import 'dart:convert';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/pages/main_reply/controller.dart';
import 'package:pilinarafuture/pages/video/reply_reply/tree.dart';

void main() {
  test('deduplicate 250 overlapping pages and project a large thread', () {
    const total = 5000;
    const size = 20;
    final all = List.generate(total, (i) {
      final root = i - i % 30 + 2;
      return ReplyInfo(
        id: Int64(i + 2),
        parent: i % 30 == 0 ? Int64.ONE : Int64(root + (i % 30 - 1) ~/ 2),
        root: Int64.ONE,
        dialog: Int64(root),
        ctime: Int64(i ~/ 5),
      );
    });
    final pages = <int>[], last = <int>[], tree = <int>[];
    for (var round = 0; round < 11; round++) {
      final input = [
        for (var start = 0; start < total; start += size)
          all.sublist(start == 0 ? 0 : start - 2, start + size),
      ];
      final controller = MainReplyController((
        oid: 1,
        replyType: 1,
        playback: null,
      ));
      final rows = <ReplyInfo>[];
      controller.loadingState.value = Success(rows);
      final clock = Stopwatch()..start();
      var tail = 0;
      for (var i = 0; i < input.length; i++) {
        if (i == input.length - 50) tail = clock.elapsedMicroseconds;
        final page = input[i];
        controller.deduplicateReplies(page, isRefresh: i == 0);
        rows.addAll(page);
      }
      final elapsed = clock.elapsedMicroseconds;
      pages.add(elapsed);
      last.add(elapsed - tail);
      expect(rows, hasLength(total));
      expect(
        List.generate(total, (i) => identical(all[i], rows[i])).every((v) => v),
        isTrue,
      );
      clock.reset();
      final branch = ReplyTree.build(
        data: rows,
        rootId: Int64.ONE,
        removed: {},
        seen: HashSet<Int64>.of(rows.map((row) => row.id)),
      );
      tree.add(clock.elapsedMicroseconds);
      expect(branch, hasLength(total));
      expect(branch.map((node) => node.reply.id).toSet(), hasLength(total));
      expect(branch.toggleCollapse(0), 29);
      expect(branch.toggleCollapse(0), 29);
      controller.dispose();
    }
    // ignore: avoid_print
    print(
      'THREAD ${jsonEncode({'pagesUs': pages, 'last50Us': last, 'treeUs': tree})}',
    );
  });
}
