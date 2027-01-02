import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

import '../../test/support/review_models.dart';
import 'reviews.dart';

/// Both variants execute the same pinned models from the test cache.
void main() {
  test('measure repeated text worker calls', () async {
    final files = {
      for (final stage in [ReviewStage.text])
        stage: await releaseFixture(stage),
    };
    final worker = ReplyInferenceWorker();
    addTearDown(worker.close);
    final rows = List.generate(80, reviewInput);
    final elapsed = <int>[];
    for (var i = 0; i < 8; i++) {
      final watch = Stopwatch()..start();
      for (final (_, text) in rows) {
        final result = await worker.predict(models: files, text: text);
        expect(result['text']?['score'], isA<num>());
      }
      elapsed.add(watch.elapsedMicroseconds);
    }
    // ignore: avoid_print
    print('TEXT $elapsed');
  }, skip: !ReplyInferenceWorker.supported);
}
