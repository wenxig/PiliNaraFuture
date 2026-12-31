import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/chat/application/message.dart';

void main() {
  test('stream a long response with interleaved snapshots', () {
    const fragment = '界面 01:23';
    const count = 4096;
    const stride = 8;
    var check = 0;
    final samples = <int>[];
    for (var pass = 0; pass < 9; pass++) {
      final message = ChatMessage(
        role: 'assistant',
        content: '',
        isStreaming: true,
      );
      final clock = Stopwatch()..start();
      for (var i = 1; i <= count; i++) {
        if (i <= count ~/ 2) {
          message.accept(reasoning: fragment);
        } else {
          message.accept(content: fragment);
        }
        if (i % stride == 0) {
          check += message.content.length + message.reasoningContent.length;
        }
      }
      samples.add(clock.elapsedMicroseconds);
      expect(message.content, fragment * (count ~/ 2));
      expect(message.reasoningContent, message.content);
    }
    expect(
      check,
      9 *
          fragment.length *
          stride *
          (count ~/ stride) *
          (count ~/ stride + 1) ~/
          2,
    );
    // ignore: avoid_print
    print('CHAT $check $samples');
  });
}
