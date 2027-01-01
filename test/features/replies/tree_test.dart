import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/application/tree.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;

ReplyInfo _row(int id, int parent, {int? dialog, int? time}) => ReplyInfo(
  id: Int64(id),
  parent: Int64(parent),
  root: Int64.ONE,
  dialog: Int64(dialog ?? 2),
  ctime: Int64(time ?? id),
);

ReplyTree _project(
  List<ReplyInfo> rows, {
  int fold = 0,
  Map<Int64, ReplyInfo> removed = const {},
}) => ReplyTree.build(
  data: rows,
  rootId: Int64.ONE,
  removed: removed,
  foldDepth: fold,
);

List<int> _ids(ReplyTree tree) => tree.map((n) => n.reply.id.toInt()).toList();

void main() {
  test('a downstream reply stays with its parent during cycle repair', () {
    final tree = _project([_row(4, 3), _row(3, 2), _row(2, 3), _row(5, 2)]);
    expect(_ids(tree), [3, 2, 5, 4]);
    expect(tree[3].parent, same(tree[0]));
    expect(tree[2].parent, same(tree[1]));
  });
  test('an unresolved dialog and its direct children use one placeholder', () {
    for (final reverse in [false, true]) {
      final rows = [_row(10, 9), _row(3, 2), _row(7, 6)];
      final tree = _project(reverse ? rows.reversed.toList() : rows);
      expect(_ids(tree), [2, 3, 6, 7, 9, 10]);
      expect(tree[0].reason, ReasonType.deleted);
      expect(tree[2].parent, same(tree[0]));
      expect(tree[4].parent, same(tree[0]));
    }
  });
  test('stale objects cannot change refreshed rows, including local IDs', () {
    final live = _row(2, 1);
    final local = _row(0, 0);
    final tree = _project([live, local, local]);
    expect(tree, hasLength(2));
    expect(tree.removeReply(_row(2, 1)), isFalse);
    expect(tree.removeReply(_row(0, 0)), isFalse);
    expect(tree.insert(_row(3, 2), parent: _row(2, 1)), isFalse);
    expect(tree.insert(_row(2, 1)), isFalse);
    expect(tree.removeReply(local), isTrue);
    expect(tree.insert(local), isTrue);
    expect(tree.insert(local), isFalse);
  });

  test('a 10000-level chain can be folded and reopened without recursion', () {
    final rows = List.generate(10000, (i) => _row(i + 2, i + 1));
    final tree = _project(rows, fold: 2);
    expect(tree, hasLength(3));
    expect(tree[2].collapsed, 9997);
    expect(tree.toggleCollapse(0), 2);
    expect(tree.visibleDescendants(0), isEmpty);
    expect(tree.toggleCollapse(0), 2);
    expect(tree.toggleCollapse(2), 9997);
    expect(tree.last.depth, 9999);
    expect(tree.last.reply, same(rows.last));
    expect(tree.toggleCollapse(0), 9999);
    expect(tree.toggleCollapse(0), 9999);
    expect(tree, hasLength(10000));
  });
  test('missing dialog, missing parent and blocked ancestors keep separate reasons', () {
    final child = _row(8, 7);
    final blocked = _row(7, 6);
    final tree = _project([child], removed: {blocked.id: blocked});
    expect(_ids(tree), [2, 6, 7, 8]);
    expect(tree.map((n) => n.reason), [
      ReasonType.deleted,
      ReasonType.deleted,
      ReasonType.blocked,
      null,
    ]);
    expect(tree[2].reply, same(blocked));
    expect(tree[3].parent, same(tree[2]));
    expect(tree[3].reply.parent, Int64(7));
  });
  test(
    'cycle, self-reply, duplicate ID and local rows do not destroy the source',
    () {
      final rows = [
        _row(6, 7),
        _row(7, 6),
        _row(8, 8),
        _row(8, 1),
        _row(0, 0),
        _row(0, 0),
      ];
      final tree = _project(rows);
      expect(_ids(tree), unorderedEquals([6, 7, 8, 0, 0]));
      expect(
        tree.where((n) => n.reply.id == Int64(8)).single.reply,
        same(rows[2]),
      );
      expect(rows, hasLength(6));
      expect(rows[2].parent, Int64(8));
      expect(tree.every((n) => n.depth <= 1), isTrue);
    },
  );
  test(
    'a hidden reply can receive a new leaf before or after a nested fold',
    () {
      final rows = [_row(2, 1), _row(3, 2), _row(4, 3), _row(5, 2)];
      final tree = _project(rows)
        ..toggleCollapse(1)
        ..toggleCollapse(0);
      final fresh = _row(6, 3, time: 3);
      expect(tree.insert(fresh, parent: rows[1]), isTrue);
      expect(tree.insert(fresh, parent: rows[1]), isFalse);
      expect(tree[0].collapsed, 2);
      expect(tree.toggleCollapse(0), 2);
      expect(tree[1].collapsed, 2);
      expect(tree.toggleCollapse(1), 2);
      expect(_ids(tree), [2, 3, 6, 4, 5]);
      expect(tree.insert(_row(8, 2, time: 4), parent: rows[0]), isTrue);
      expect(_ids(tree), [2, 3, 6, 4, 8, 5]);
      expect(tree.insert(_row(9, 1, time: 1)), isTrue);
      expect(_ids(tree), [9, 2, 3, 6, 4, 8, 5]);
      expect(tree.removeReply(rows[1]), isTrue);
      expect(tree.removeReply(rows[1]), isFalse);
      expect(tree[2].reason, ReasonType.deleted);
      expect(tree.removeReply(fresh), isTrue);
      expect(_ids(tree), [9, 2, 3, 4, 8, 5]);
    },
  );
}
