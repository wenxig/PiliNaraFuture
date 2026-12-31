import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/chat/application/message.dart';
import 'package:pilinarafuture/features/chat/application/prompt.dart';
import 'package:pilinarafuture/features/chat/application/response.dart';
import 'package:pilinarafuture/features/chat/domain/delta.dart';
import 'package:pilinarafuture/observability/performance.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(appPerformance.clear);

  ChatMessage answer() =>
      ChatMessage(role: 'assistant', content: '', isStreaming: true);

  test('chapter context attaches once to the next user prompt, local messages and thoughts stay local', () {
    ChatMessage chapter(String payload) => ChatMessage(
      role: 'system',
      content: 'private-divider',
      isDivider: true,
      contextPayload: payload,
    );
    final messages = [
      chapter('p1'),
      ChatMessage(
        role: 'assistant',
        content: 'private-notice',
        isLocalNotice: true,
      ),
      chapter('p2'),
      ChatMessage(role: 'user', content: 'private-short', apiContent: 'prompt'),
      answer()
        ..accept(reasoning: 'private-thought', content: 'answer')
        ..finish(),
      ChatMessage(role: 'user', content: 'again'),
      answer(),
    ];
    final multi = ChatPrompt.build(messages, chapters: 'directory');
    expect(multi.first['content'], endsWith('\n\ndirectory'));
    expect(multi.skip(1), [
      {'role': 'user', 'content': '【已载入分P上下文】\np1\n\np2\n\n【用户请求】\nprompt'},
      {'role': 'assistant', 'content': 'answer'},
      {'role': 'user', 'content': 'again'},
    ]);
    final single = ChatPrompt.build(messages, video: 'subtitle');
    expect(single[1], {'role': 'system', 'content': 'subtitle'});
    expect(single[2]['content'], 'prompt');
    final plain = ChatPrompt.build(messages);
    expect(plain.first, isNot(single.first));
    expect(plain.skip(1), single.skip(2));
    expect(jsonEncode([multi, single, plain]), isNot(contains('private-')));
  });

  test('empty, cancelled, failed and successful streams report only timing and outcomes', () async {
    final reply = answer();
    const part = AiStreamDelta(
      contentDelta: 'private-reply',
      reasoningDelta: 'private-reason',
    );
    appPerformance.start();
    expect(
      await receiveAnswer(
        reply,
        Stream.value(const AiStreamDelta()),
        current: () => true,
      ),
      Outcome.incomplete,
    );
    expect(
      await receiveAnswer(reply, Stream.value(part), current: () => false),
      Outcome.cancelled,
    );
    await expectLater(
      receiveAnswer(
        reply,
        Stream.error(StateError('private-details')),
        current: () => true,
      ),
      throwsStateError,
    );
    expect(reply.hasContent, isFalse);
    var active = true;
    Stream<AiStreamDelta> cancelled() async* {
      yield part;
      active = false;
      yield part;
    }

    expect(
      await receiveAnswer(reply, cancelled(), current: () => active),
      Outcome.cancelled,
    );
    expect(reply.content, 'private-reply');
    expect(
      await receiveAnswer(answer(), Stream.value(part), current: () => true),
      Outcome.success,
    );
    await appPerformance.stop();
    final report = appPerformance.report!;
    expect(report.operations[Operation.chatResponse]!.outcomes, {
      Outcome.cancelled: 2,
      Outcome.failed: 1,
      Outcome.incomplete: 1,
      Outcome.success: 1,
    });
    expect(report.operations[Operation.chatFirstDelta]!.outcomes, {
      Outcome.cancelled: 1,
      Outcome.failed: 1,
      Outcome.incomplete: 1,
      Outcome.success: 2,
    });
    expect(jsonEncode(report.toJson()), isNot(contains('private-')));
  });
}
