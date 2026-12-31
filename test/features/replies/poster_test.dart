import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/replies/application/rows.dart';
import 'package:pilinarafuture/features/replies/domain/share.dart';
import 'package:pilinarafuture/features/replies/presentation/poster.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;

ReplyInfo row(int id, int parent, {int oid = 6}) => ReplyInfo(
  oid: Int64(oid),
  type: Int64.ONE,
  id: Int64(id),
  parent: Int64(parent),
  root: parent == 0 ? Int64.ZERO : Int64.ONE,
);
void main() {
  test('分享追溯父级只读取同一主题，乱序、缺失与异常循环都能终止', () {
    final root = row(1, 0), parent = row(2, 1), item = row(3, 2);
    expect(replyChain([item, parent, row(2, 1, oid: 7)], item, root), [
      root,
      parent,
      item,
    ]);
    expect(replyChain([], item, root), [root, item]);
    expect(replyChain([item, parent], item, row(1, 0, oid: 8)), [parent, item]);
    final broken = row(2, 3);
    expect(replyChain([item, broken], item, null), [broken, item]);
  });
  testWidgets('楼中楼海报按打开时的顺序排版，以根评论生成二维码', (tester) async {
    final entries = [row(1, 0), row(2, 1), row(3, 2)];
    final seen = <(int, bool)>[];
    final poster = replyPoster(
      item: entries.last,
      chain: entries,
      share: const ReplyShare(
        video: true,
        part: 3,
        title: 'Title',
        square: true,
      ),
      row: (reply, divider) {
        seen.add((reply.id.toInt(), divider));
        return Text('row ${reply.id}');
      },
    );
    entries.clear();
    expect(poster.square, isTrue);
    expect(poster.title, 'Title');
    expect(Uri.parse(poster.uri).queryParameters, {
      'comment_on': '1',
      'comment_root_id': '1',
      'p': '3',
    });
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: poster.child)));
    expect(seen, [(1, false), (2, true), (3, true)]);
    expect(find.byType(Divider), findsOneWidget);
    expect(find.text('row 3'), findsOneWidget);
  });
  test('单条子评论单独保留锚点，失效的空链回落至当前评论', () {
    for (final chain in [null, <ReplyInfo>[]]) {
      final poster = replyPoster(
        item: row(3, 2),
        chain: chain,
        share: const ReplyShare(),
        row: (item, divider) {
          expect(divider, isFalse);
          expect(item.id, Int64(3));
          return const SizedBox();
        },
      );
      expect(Uri.parse(poster.uri).queryParameters, {
        'comment_on': '1',
        'comment_root_id': '1',
        'comment_secondary_id': '3',
      });
    }
  });
}
