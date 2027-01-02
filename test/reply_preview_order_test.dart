import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/application/preview_order.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;

void main() {
  ReplyInfo row(int id, [int parent = 0]) =>
      ReplyInfo(id: Int64(id), parent: Int64(parent));

  test('预览先显示被回复的评论，删除仍使用原下标', () {
    final replies = [row(2, 1), row(1)];
    final order = previewReplyOrder(replies);
    expect(order, [1, 0]);
    expect(replies.removeAt(order.first).id, Int64(1));
  });

  test('多级回复先显示祖先，同级回复保持原顺序', () {
    expect(previewReplyOrder([row(3, 2), row(4, 2), row(2, 1), row(1)]), [
      3,
      2,
      0,
      1,
    ]);
  });

  test('预览外的父评论不影响顺序', () {
    expect(previewReplyOrder([row(3, 9), row(1), row(2, 1)]), [0, 1, 2]);
  });

  test('循环引用不会遗漏或重复显示评论', () {
    expect(previewReplyOrder([row(1, 2), row(2, 1)]), unorderedEquals([0, 1]));
  });
}
