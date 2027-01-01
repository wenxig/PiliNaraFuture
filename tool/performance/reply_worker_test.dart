import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

import '../../test/support/review_models.dart';
import 'reviews.dart';

/// Both variants execute the same pinned models from the test cache.
void main() {
  test('compare separate and combined sender-first worker calls', () async {
    final files = {
      for (final stage in [ReviewStage.text, ReviewStage.username])
        stage: await releaseFixture(stage),
    };
    final worker = ReplyInferenceWorker();
    addTearDown(worker.close);
    final rows = List.generate(80, reviewInput);
    final separate = <int>[], combined = <int>[];
    for (var round = 0; round < 8; round++) {
      final outputs = <List<Decisions>>[];
      for (final batch in [round.isOdd, round.isEven]) {
        final results = <Decisions>[];
        final watch = Stopwatch()..start();
        for (final (name, text) in rows) {
          results.add(
            batch
                ? await worker.predict(
                    models: files,
                    sender: name,
                    username: name,
                    text: text,
                  )
                : {
                    ...await worker.predict(
                      models: files,
                      sender: name,
                      username: name,
                    ),
                    ...await worker.predict(
                      models: files,
                      sender: name,
                      text: text,
                    ),
                  },
          );
        }
        (batch ? combined : separate).add(watch.elapsedMicroseconds);
        outputs.add(results);
      }
      for (final row in outputs.first) {
        expect(row['username']?['label'], isA<String>());
        expect(row['text']?['score'], isA<num>());
      }
      expect(outputs.first, outputs.last);
    }
    // ignore: avoid_print
    print('SEPARATE $separate COMBINED $combined');
  }, skip: !ReplyInferenceWorker.supported);
}
