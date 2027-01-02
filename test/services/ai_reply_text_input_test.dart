import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/domain/text_input.dart';

void main() {
  test(
    'removes repeated leading reply prefixes with mixed-width punctuation',
    () {
      expect(prepareAiReplyText('　回复 ＠甲　：回复 @乙 : 回覆＠叁：原评论。', {}), '原评论。');
      expect(prepareAiReplyText('回复 @昵称 :  \n ', {}), '');
    },
  );

  test('keeps reply wording outside the leading prefix', () {
    expect(prepareAiReplyText('正文提到“回复 @昵称 ：你好”', {}), '正文提到“回复 @用户1 ：你好”');
    expect(prepareAiReplyText('回复 @昵称 不带冒号', {}), '回复 @用户1 不带冒号');
  });

  test('assigns stable placeholders in first appearance order per comment', () {
    expect(
      prepareAiReplyText('回复 @被回复人：@甲@乙，＠甲！@被回复人 你好', {}),
      '@用户1@用户2，@用户1！@用户3 你好',
    );
    expect(prepareAiReplyText('@被回复人 好', {}), '@用户1 好');
  });

  test('uses the longest API nickname and handles whitespace and emoji', () {
    expect(
      prepareAiReplyText('@林间 小鹿🦌　和@林间，另有@测试.(点) 与@未知', {
        '林间',
        '林间 小鹿🦌',
        '测试.(点)',
      }),
      '@用户1　和@用户2，另有@用户3 与@用户4',
    );
    expect(prepareAiReplyText('@小明和小花', {'小明'}), '@用户1');
  });

  test('keeps email addresses, URLs and standalone markers intact', () {
    const text =
        '联系 test.user+a@example.com 或 https://example.com/@page，@用户名、@';
    expect(
      prepareAiReplyText(text, {}),
      '联系 test.user+a@example.com 或 https://example.com/@page，@用户1、@',
    );
    expect(prepareAiReplyText('正文： 你好\n', {}), '正文： 你好\n');
  });
}
