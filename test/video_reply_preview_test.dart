import 'package:fixnum/fixnum.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/presentation/reveal.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo, Content;
import 'package:pilinarafuture/models/dynamics/result.dart';

void main() {
  ModuleInteractionItem item({int type = 1, String? id}) =>
      ModuleInteractionItem.fromJson({
        'type': type,
        'rpid_str': id,
        'desc': <String, dynamic>{
          'rich_text_nodes': [
            <String, dynamic>{
              'type': 'RICH_TEXT_NODE_TYPE_AT',
              'rid': '37',
              'orig_text': '用户：',
            },
            <String, dynamic>{'orig_text': '真的'},
            <String, dynamic>{'orig_text': '[笑哭]…'},
          ],
        },
      });
  ReplyInfo reply(int id, int mid, String body) => ReplyInfo(
    id: Int64(id),
    mid: Int64(mid),
    content: Content(message: body),
  );

  test('点赞不跳评论，保留长评论 ID，作者 UID 不作为评论 ID', () {
    expect(item(type: 0).preview, isNull);
    expect(
      item(id: '987654321098765432').preview!.id.toString(),
      '987654321098765432',
    );
    expect(item().preview!.id, isNull);
    expect(item().preview!.mid, Int64(37));
  });

  test('截断预览同时匹配作者和正文，跳过歧义', () {
    final preview = item().preview!;
    final match = reply(2, 37, '真的[笑哭]很好');
    final rows = [reply(1, 38, '真的[笑哭]很好'), reply(3, 37, '真的')];
    expect(preview.locate(rows), isNull);
    rows.add(match);
    expect(preview.locate(rows), same(match));
    rows.add(reply(4, 37, '真的[笑哭]好看'));
    expect(preview.locate(rows), isNull);
  });

  testWidgets('滚动到尚未构建的变高评论，定位后才允许高亮', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    final target = GlobalKey();
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ListView.builder(
          controller: controller,
          itemCount: 45,
          itemBuilder: (_, index) => SizedBox(
            key: index == 28 ? target : null,
            height: index.isEven ? 170 : 90,
          ),
        ),
      ),
    );
    expect(target.currentContext, isNull);
    final located = revealReply(controller.position, target, () => true);
    await tester.pumpAndSettle();
    expect(await located, isTrue);
    expect(tester.getTopLeft(find.byKey(target)).dy, inInclusiveRange(0, 400));
    expect(
      await revealReply(controller.position, target, () => false),
      isFalse,
    );
  });
}
