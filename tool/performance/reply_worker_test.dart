import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

import '../../test/support/review_models.dart';

/// Both variants execute the same pinned models from the test cache.
void main() {
  test('compare separate and combined sender-first worker calls', () async {
    final files = {
      for (final stage in [ReviewStage.text, ReviewStage.username])
        stage: await releaseFixture(stage),
    };
    final worker = ReplyInferenceWorker();
    addTearDown(worker.close);
    const names = ['鲸鱼', '普通用户', '旅途中的大肥鱼', '你是风儿'];
    const texts = [
      '画面很好看。',
      '具体来说，这个问题没有标准答案。关键是找到适合自己的方式。',
      '第一段好像是上期拍的？',
      '今天也来看视频了。',
    ];
    final rows = List.generate(
      80,
      (i) => (names[i % 4], '${texts[(i ~/ 4) % 4]} $i'),
    );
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
