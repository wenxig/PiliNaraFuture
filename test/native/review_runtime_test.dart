import 'dart:io';

import 'package:anti_deepseek/anti_deepseek.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

import '../support/review_models.dart';

void main() {
  test(
    'the application asset manifest does not contain review weights',
    () async {
      final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
      final weights = {for (final asset in ModelAsset.values) asset.filename};
      expect(
        assets.listAssets().where(
          (name) =>
              weights.contains(name.split('/').last) ||
              name.startsWith('packages/anti_deepseek/') &&
                  RegExp(r'\.(onnx|ort|npz|safetensors)$').hasMatch(name),
        ),
        isEmpty,
      );
    },
  );

  test('worker activation validates graphs in isolation, missing and corrupt files fail per stage', () async {
    final text = await releaseFixture(.text);
    final name = await releaseFixture(.username);
    await ReplyInferenceWorker.validate(text);
    await ReplyInferenceWorker.validate(name);
    final worker = ReplyInferenceWorker();
    addTearDown(worker.close);
    final missing = await worker.predict(
      models: {ReviewStage.text: text},
      text: '你好',
      username: '鲸鱼',
    );
    expect(missing['text']?['threshold'], isA<num>());
    expect(missing['username']?['skipped'], ReviewStage.username.missing);
    final broken = (
      package: text.package,
      graph: 'private-test-file.invalid',
      sidecar: null,
    );
    await expectLater(
      ReplyInferenceWorker.validate(broken),
      throwsFormatException,
    );
    final both = await worker.predict(
      models: <ReviewStage, InstalledModel>{.text: broken, .username: name},
      text: '你好',
      username: '鲸鱼',
    );
    expect(both['text']?['error'], '模型推理失败');
    expect(both['username']?['label'], 'control');
    final restored = await worker.predict(
      models: {ReviewStage.text: text},
      text: '你好',
    );
    expect(restored['text'], missing['text']);
  });

  test(
    'the native asset rejects a corrupt graph without leaking its contents',
    () async {
      final temp = await Directory.systemTemp.createTemp('invalid-graph');
      addTearDown(() => temp.delete(recursive: true));
      final graph = await File.fromUri(temp.uri.resolve('private.onnx'))
          .writeAsString('not a graph');
      expect(
        () => LocalDetector(.text, graph.path, validate: true),
        throwsA(
          isA<FormatException>().having(
            (e) => e.toString(),
            'description',
            isNot(contains('private')),
          ),
        ),
      );
    },
  );

  test(
    'downloadable v1.3 text and username graphs use independent sessions',
    () async {
      final weights = await releaseFixture(ReviewStage.text);
      final sender = await releaseFixture(ReviewStage.username);
      final text = LocalDetector(.text, weights.graph, validate: true);
      addTearDown(text.close);
      final name = LocalDetector(
        .username,
        sender.graph,
        sidecar: sender.sidecar,
        validate: true,
      );
      addTearDown(name.close);
      expect(name.predict('旅途中的大肥鱼')['label'], 'avatar_match');
      expect(name.predict('鲸鱼')['label'], 'control');
      final sample = text.predict('具体来说，这个问题没有标准答案。关键是找到适合自己的方式。');
      expect(sample['likeDeepSeek'], isTrue);
      expect(sample['threshold'], closeTo(1.511063542337932, 1e-10));
      expect(
        text.predict('好' * 24)['threshold'],
        closeTo(3.2923597573344883, 1e-10),
      );
      expect(() => text.predict(' '), throwsFormatException);
      text.close();
      expect(() => text.predict('after close'), throwsStateError);
      expect(name.predict('小鱼')['label'], isA<String>());
    },
    timeout: const Timeout(Duration(minutes: 6)),
  );
}
