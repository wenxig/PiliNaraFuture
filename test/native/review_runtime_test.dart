import 'dart:convert';
import 'dart:io';

import 'package:anti_deepseek/anti_deepseek.dart';
import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/application/model_library.dart';
import 'package:pilinarafuture/features/replies/data/model_source.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/data/worker.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

import '../../tool/check_review_artifact.dart' show isReviewWeight;
import '../support/model_source.dart';
import '../support/review_models.dart';

void main() {
  if (Platform.environment['PILI_MODEL_TIERS'] case final dir?) {
    _registerTierUpgrade(Directory(dir));
  }
  if (Platform.environment['PILI_MODEL_CANDIDATES'] case final input?) {
    test('real compact updates retain username handling and survive incompatible updates and restart', () async {
      final root = await Directory.systemTemp.createTemp('pili_candidate');
      addTearDown(() => root.delete(recursive: true));
      final installed = await installReviewFixtures(root);
      final source = FakeModelSource();
      final store = ModelStore(
        Directory.fromUri(root.uri.resolve('anti-deepseek/')),
      );
      final worker = ReplyInferenceWorker();
      addTearDown(worker.close);
      Future<ModelLibrary> open() async {
        final library = ModelLibrary(
          store: store,
          source: source,
          validate: ReplyInferenceWorker.validate,
          onChange: (_) => worker.reset(),
        );
        addTearDown(library.close);
        await library.open();
        return library;
      }

      var library = await open();
      final original = library.installed(.text)!;
      expect(original.package.tag, 'v1.3.0');
      Future<num> score(String name) async {
        final result = await worker.predict(
          models: library.snapshot(),
          sender: name,
          username: name,
          text: '这段镜头的光影很漂亮。期待下次更新！',
        );
        expect(result['username']?['label'], isA<String>());
        final text = result['text']!;
        expect(text['threshold'], isA<num>());
        expect(text['likeDeepSeek'], isA<bool>());
        return text['score'] as num;
      }

      const first = '蓝色小鱼';
      const second = '路过的观众';
      expect(await score(first), await score(second));
      var previous = original;
      for (final (index, asset) in [
        ModelAsset.compact,
        ModelAsset.named,
      ].indexed) {
        final candidate = File.fromUri(
          Directory(input).uri.resolve(asset.filename),
        );
        source
          ..tag = 'v2.0.$index'
          ..files = {asset: await candidate.readAsBytes()};
        await library.refresh();
        expect(library.updateAvailable(.text), isTrue);
        await library.install(.text);
        expect(library.issue(.text), isNull);
        final current = library.installed(.text)!;
        expect(current.package.graph.asset, asset);
        expect(current.package.tag, source.tag);
        expect(
          library.installed(.username)?.graph,
          installed[ReviewStage.username]?.graph,
        );
        expect(File(previous.graph).existsSync(), isFalse);
        final a = await score(first);
        final b = await score(second);
        expect(a.isFinite && b.isFinite, isTrue);
        expect(a == b, asset == .compact);
        previous = current;
      }
      final good = await score(first);
      // A valid checksum and a valid ONNX graph do not guarantee that the
      // graph implements the classifier indicated by its release filename.
      source
        ..tag = 'v2.0.2'
        ..files = {
          .named: await File(installed[ReviewStage.username]!.graph)
              .readAsBytes(),
        };
      await library.refresh();
      await library.install(.text);
      expect(library.issue(.text), ModelIssue.incompatible);
      expect(library.installed(.text)!.graph, previous.graph);
      expect(await score(first), good);
      await library.close();
      await worker.reset();
      library = await open();
      expect(library.installed(.text)!.graph, previous.graph);
      expect(await score(first), good);
    }, timeout: const Timeout(Duration(minutes: 4)));
  }

  test(
    'the application asset manifest does not contain review weights',
    () async {
      final assets = await AssetManifest.loadFromAssetBundle(rootBundle);
      expect(assets.listAssets().where(isReviewWeight), isEmpty);
    },
  );

  test(
    'worker keeps paths captured at submission and rejects a mismatched stage',
    () async {
      final text = await releaseFixture(.text);
      final name = await releaseFixture(.username);
      final files = <ReviewStage, InstalledModel>{.text: text, .username: name};
      final worker = ReplyInferenceWorker();
      addTearDown(worker.close);
      final first = worker.predict(models: files, username: '鲸鱼', text: '早上好');
      // Change the map before either call can dispatch to the worker.
      files
        ..remove(ReviewStage.text)
        ..[.username] = text;
      final second = worker.predict(models: files, username: '鲸鱼', text: '早上好');
      final initial = await first;
      expect(initial['text']?['score'], isA<num>());
      expect(initial['username']?['label'], isA<String>());
      expect(await second, {
        'text': {'skipped': ReviewStage.text.missing},
        'username': {'skipped': ReviewStage.username.missing},
      });
      final next = await worker.predict(
        models: {.username: name},
        username: '鲸鱼',
      );
      expect(next, {'username': initial['username']});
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

/// Simulate successive releases of the same graph name. Copy the file
/// directly to staging instead of buffering a whole model twice in Dart.
final class _LocalRelease implements ModelSource {
  late String tag;
  late File graph;
  late String digest;

  @override
  Future<Object?> latest(CancelToken cancel) async => {
    'tag_name': tag,
    'assets': [ModelBlob(.compact, await graph.length(), digest).toJson()],
  };
  @override
  Future<void> transfer(
    ModelPackage package,
    ModelBlob blob,
    File part,
    CancelToken cancel,
    void Function(int received) progress,
  ) async {
    expect(package.tag, tag);
    expect(blob.sha256, digest);
    await graph.copy(part.path);
    progress(blob.size);
  }
}

void _registerTierUpgrade(Directory source) {
  test(
    'three standalone text tiers activate, preserve other models and restore',
    () async {
      final root = await Directory.systemTemp.createTemp('pili-text-tier-');
      addTearDown(() => root.delete(recursive: true));
      final prior = await installReviewFixtures(root);
      final store = ModelStore(
        Directory.fromUri(root.uri.resolve('anti-deepseek/')),
      );
      final release = _LocalRelease();
      final worker = ReplyInferenceWorker();
      addTearDown(worker.close);
      Future<ModelLibrary> open() async {
        final library = ModelLibrary(
          store: store,
          source: release,
          supported: ReplyInferenceWorker.supported,
          validate: ReplyInferenceWorker.validate,
          onChange: (_) => worker.reset(),
        );
        addTearDown(library.close);
        await library.open();
        return library;
      }

      var library = await open();
      var previous = library.installed(.text)!;
      for (final (i, level) in ['low', 'medium', 'high'].indexed) {
        final folder = source.uri.resolve('$level/');
        final data = jsonDecode(
          await File.fromUri(
            folder.resolve('checkpoints/text/calibration.json'),
          ).readAsString(),
        ) as Map<String, dynamic>;
        final points = data['points'] as Map<String, dynamic>;
        final guarded = (points['guarded'] as List<Object?>).cast<num>();
        expect(guarded, hasLength(2));
        release
          ..tag = 'v3.0.$i'
          ..digest = data['model'] as String
          ..graph = File.fromUri(folder.resolve('compact.onnx'));
        await library.refresh();
        expect(library.updateAvailable(.text), isTrue);
        await library.install(.text);
        expect(library.issue(.text), isNull, reason: level);
        final active = library.installed(.text)!;
        expect(active.package.graph.sha256, release.digest);
        expect(File(previous.graph).existsSync(), isFalse);
        expect(
          library.installed(.username)?.graph,
          prior[ReviewStage.username]?.graph,
        );

        Future<Decisions> predict(String body, String sender) => worker.predict(
          models: library.snapshot(),
          text: body,
          sender: sender,
          username: sender,
        );
        for (final n in [1, 24, 25, 256, 300]) {
          final text = '　${'弹' * (n - 1)}😀 ';
          final result = await predict(text, '鲸鱼');
          final body = result['text']!;
          expect(body['threshold'], guarded[n <= 24 ? 1 : 0]);
          expect(
            body['likeDeepSeek'],
            (body['score'] as num) >= (body['threshold'] as num),
          );
          expect(result['username']?['label'], isA<String>());
          expect((await predict(text, '路过的人'))['text'], body);
        }
        final saved = await predict('第一个镜头是什么时候拍的？', '鲸鱼');
        await worker.reset();
        await library.close();
        library = await open();
        expect(library.installed(.text)?.graph, active.graph);
        expect(await predict('第一个镜头是什么时候拍的？', '鲸鱼'), saved);
        previous = active;
      }
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}
