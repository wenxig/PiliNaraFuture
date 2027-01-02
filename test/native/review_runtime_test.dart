import 'package:anti_deepseek/anti_deepseek.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

import '../../tool/check_review_artifact.dart' show isReviewWeight;
import '../support/review_models.dart';

void main() {
  test(
    'the application asset manifest does not contain review weights',
    () async {
      final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
      expect(assets.listAssets().where(isReviewWeight), isEmpty);
    },
  );

  for (final (tier, cut) in [
    (ModelAsset.linearLow, -0.9555155492532341),
    (ModelAsset.neuralLite, 2.8882745504379272),
  ]) {
    test(
      'real ${tier.tier} uses the published cutoff for short and long text',
      () async {
        final fixture = await releaseFixture(.text, tier: tier);
        await ReplyInferenceWorker.validate(fixture);
        final detector = LocalDetector(.text, fixture.graph);
        addTearDown(detector.close);
        final short = detector.predict('这一幕我看了两遍');
        expect(short['threshold'], closeTo(cut, 1e-10));
        expect(short['likeDeepSeek'], isFalse);
        if (tier == ModelAsset.linearLow) {
          expect(short['score'], closeTo(-3.1161802815640387, 1e-9));
        }
        expect(detector.predict('好' * 25)['threshold'], short['threshold']);
        expect(() => detector.predict(' '), throwsFormatException);
        detector.close();
        expect(() => detector.predict('after close'), throwsStateError);
      },
    );
  }
  test('worker preserves the submitted paths and fails per stage', () async {
    final model = await releaseFixture(.text, tier: .linearLow);
    final worker = ReplyInferenceWorker();
    addTearDown(worker.close);
    final files = {ReviewStage.text: model};
    final pending = worker.predict(models: files, text: '你好');
    files.clear();
    expect((await pending)['text']?['score'], isA<num>());
    expect(
      (await worker.predict(models: files, text: '你好'))['text']?['skipped'],
      ReviewStage.text.missing,
    );
  });
}
