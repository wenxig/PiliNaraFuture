import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/chat/application/message.dart';
import 'package:pilinarafuture/features/chat/presentation/answer.dart';
import 'package:pilinarafuture/state/signals.dart';

void main() {
  late Duration now;
  late ChatMessage reply;
  setUp(() {
    now = Duration.zero;
    reply = ChatMessage(
      role: 'assistant',
      content: '',
      isStreaming: true,
      now: () => now,
    );
  });

  test('a combined event publishes once and freezes elapsed time on the first answer', () {
    final events = <(String, String, bool)>[];
    addTearDown(
      reply.updates.listenChanges((message) {
        events.add((
          message.reasoningContent,
          message.content,
          message.isReasoningExpanded,
        ));
      }),
    );
    reply
      ..accept()
      ..accept(reasoning: ' ');
    expect(reply.hasReasoning, isFalse);
    now = const Duration(milliseconds: 500);
    reply.accept(reasoning: 'why', content: 'a');
    now = const Duration(seconds: 60);
    reply.accept(reasoning: '?', content: 'b');
    expect(reply.reasoningSeconds, 0.5);
    expect(reply.timing, isFalse);
    expect(reply.hasReasoning, isTrue);
    reply
      ..finish()
      ..finish()
      ..accept(content: 'late');
    expect(reply.isStreaming, isFalse);
    expect(events, [
      (' ', '', true),
      (' why', 'a', false),
      (' why?', 'ab', false),
      (' why?', 'ab', false),
    ]);
  });

  testWidgets(
    'a burst rebuilds the active answer once and the timer only the label',
    (tester) async {
      final old = ChatMessage(role: 'assistant', content: 'older');
      var previous = 0;
      var active = 0;
      var ticks = 0;
      final messages = [old, reply];
      Widget surface(bool enabled) => TickerMode(
        enabled: enabled,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            children: [
              for (final message in messages)
                AnswerBuilder(
                  message: message,
                  builder: (current) {
                    if (current == old) {
                      previous++;
                      return Text(current.content);
                    }
                    active++;
                    return ReasoningTime(
                      message: current,
                      builder: (seconds) {
                        ticks++;
                        return Text(seconds.toStringAsFixed(1));
                      },
                    );
                  },
                ),
            ],
          ),
        ),
      );
      await tester.pumpWidget(surface(true));
      for (var i = 0; i < 100; i++) {
        reply.accept(reasoning: 'r');
      }
      await tester.pump();
      expect((previous, active, ticks), (1, 2, 2));
      now = const Duration(milliseconds: 200);
      await tester.pump(now);
      expect((previous, active, ticks), (1, 2, 3));
      expect(find.text('0.2'), findsOneWidget);
      await tester.pumpWidget(surface(false));
      final hidden = ticks;
      now = const Duration(seconds: 30);
      await tester.pump(now);
      expect(ticks, hidden);
      await tester.pumpWidget(surface(true));
      expect(find.text('30.0'), findsOneWidget);
      reply.finish();
      await tester.pump();
      final stopped = ticks;
      now = const Duration(seconds: 35);
      await tester.pump(const Duration(seconds: 5));
      expect(ticks, stopped);
      expect(reply.reasoningSeconds, 30);
      expect(reply.reasoningContent, 'r' * 100);
    },
  );

  testWidgets('unmounting leaves a running answer intact with no polling', (
    tester,
  ) async {
    reply.accept(reasoning: 'start');
    await tester.pumpWidget(
      ReasoningTime(message: reply, builder: (_) => const SizedBox()),
    );
    await tester.pumpWidget(const SizedBox());
    reply.accept(content: 'end');
    expect(reply.content, 'end');
  });
}
