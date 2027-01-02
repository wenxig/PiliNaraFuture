import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/replies/presentation/menu.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show Member, ReplyInfo;

void main() {
  List<ReplyAction> actions(
    int mid, {
    bool root = true,
    bool chain = false,
    bool debug = false,
  }) => replyActions(
    actor: Int64(mid),
    author: Int64(7),
    item: ReplyInfo(
      id: Int64(10),
      root: Int64(9),
      member: Member(mid: Int64(5)),
      mid: Int64(5),
    ),
    topLevel: root,
    thread: chain,
    debugArchive: debug,
    colors: const ColorScheme.light(),
  ).map((choice) => choice.value).toList();
  test('本地屏蔽、服务端举报与置顶按身份和层级选择', () {
    expect(actions(0), contains(ReplyAction.block));
    expect(actions(0), isNot(contains(ReplyAction.report)));
    expect(actions(1), contains(ReplyAction.report));
    expect(actions(1), isNot(contains(ReplyAction.remove)));
    expect(actions(5), contains(ReplyAction.remove));
    expect(actions(5), isNot(contains(ReplyAction.pin)));
    expect(actions(7), containsAll([ReplyAction.pin, ReplyAction.remove]));
    expect(actions(7, root: false), isNot(contains(ReplyAction.pin)));
  });
  test('仅提供楼中楼上下文时显示会话海报，调试操作独立于普通选项', () {
    expect(actions(7), isNot(contains(ReplyAction.thread)));
    expect(
      actions(7, chain: true),
      containsAll([
        ReplyAction.thread,
        ReplyAction.poster,
        ReplyAction.copy,
        ReplyAction.select,
      ]),
    );
    expect(actions(1, debug: true).skip(3), actions(1));
  });
}
