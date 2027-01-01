import 'dart:io';

import 'package:crypto/crypto.dart';

import 'package:pilinarafuture/features/replies/data/model_source.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

/// The old app's test library embedded its own training weights. Keep the
/// same release assertions using a test-only cache, never a Flutter asset.
Future<InstalledModel> releaseFixture(ReviewStage stage) async {
  final package = bundledCatalog[stage]!;
  final cache = Directory(
    Platform.environment['PILI_MODEL_TEST_DIR'] ??
        '.dart_tool/pili-model-test/${package.tag}',
  ).absolute;
  await cache.create(recursive: true);
  Future<String> weight(ModelBlob blob) async {
    final file = File.fromUri(cache.uri.resolve(blob.asset.filename));
    Future<bool> valid(File f) async =>
        f.existsSync() &&
        f.lengthSync() == blob.size &&
        (await sha256.bind(f.openRead()).first).toString() == blob.sha256;
    if (await valid(file)) return file.path;
    if (Platform.environment.containsKey('PILI_MODEL_TEST_DIR')) {
      throw StateError('Missing or invalid test file: ${blob.asset.filename}');
    }
    final tmp = await cache.createTemp('fetch-');
    try {
      final part = File.fromUri(tmp.uri.resolve('weights.part'));
      for (final location in modelLocations(package, blob)) {
        final fetch = await Process.run('curl', [
          '--fail',
          '--silent',
          '--show-error',
          '--location',
          '--retry',
          '2',
          '--connect-timeout',
          '12',
          '--max-time',
          '120',
          if (location.accept case final mediaType?) ...[
            '--header',
            'Accept: $mediaType',
          ],
          '--output',
          part.path,
          location.uri.toString(),
        ]);
        if (fetch.exitCode == 0) break;
      }
      if (!await valid(part)) {
        throw StateError(
          'Cannot prepare ${blob.asset.filename}. Provide a verified offline copy via PILI_MODEL_TEST_DIR.',
        );
      }
      if (!await valid(file)) await part.rename(file.path);
      return file.path;
    } finally {
      await tmp.delete(recursive: true);
    }
  }

  return (
    package: package,
    graph: await weight(package.graph),
    sidecar: package.sidecar == null ? null : await weight(package.sidecar!),
  );
}

Future<Map<ReviewStage, InstalledModel>> installReviewFixtures(
  Directory root,
) async {
  final store = ModelStore(
    Directory.fromUri(root.uri.resolve('anti-deepseek/')),
  );
  final fixtures = <ReviewStage, InstalledModel>{};
  for (final stage in [ReviewStage.text, ReviewStage.username]) {
    final model = await releaseFixture(stage);
    for (final blob in model.package.files) {
      final path = blob == model.package.graph ? model.graph : model.sidecar!;
      await store.write(stage, blob, (part) => File(path).copy(part.path));
    }
    await store.activate(model.package);
    fixtures[stage] = store.locate(model.package);
  }
  return fixtures;
}
