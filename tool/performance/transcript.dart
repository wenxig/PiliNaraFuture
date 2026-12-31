import 'dart:convert';
import 'dart:isolate';

import 'package:pilinarafuture/features/subtitles/application/transcript.dart';

/// Same work and result check on the main isolate and a background isolate.
/// The event-loop measurement includes copying the input for the worker.
/// Run with dart tool/performance/transcript.dart.
Future<void> main() async {
  for (final size in [50, 200, 500, 1000, 2000, 5000, 10000]) {
    final cues = List.generate(
      size,
      (index) => <String, Object>{
        'from': index * 2.7,
        'content': '第$index行字幕然后呢这是一段用于验证的文本，每一句都包括时间和完整的句子。',
      },
    );
    final sync = <int>[];
    final off = <int>[];
    final loop = <int>[];
    var length = 0;
    for (var pass = 0; pass < 9; pass++) {
      final clock = Stopwatch()..start();
      final direct = Transcript.forAnalysis(cues);
      sync.add(clock.elapsedMicroseconds);
      length = direct.text.length;
      clock.reset();
      final result = Isolate.run(() => Transcript.forAnalysis(cues));
      await Future<void>.delayed(Duration.zero);
      loop.add(clock.elapsedMicroseconds);
      final worker = await result;
      off.add(clock.elapsedMicroseconds);
      if (direct != worker) throw StateError('Worker changed the transcript');
    }
    // ignore: avoid_print
    print(
      jsonEncode({
        'cues': size,
        'length': length,
        'directUs': sync,
        'workerUs': off,
        'eventLoopUs': loop,
      }),
    );
  }
}
