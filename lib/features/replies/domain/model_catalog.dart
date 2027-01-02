import 'package:collection/collection.dart';

import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

/// File names come from this allowlist, never from a release or backup.
enum ModelAsset {
  linearLow('linear-low'),
  linearMedium('linear-medium'),
  linearHigh('linear-high'),
  neuralLite('neural-lite'),
  neuralLow('neural-low'),
  neuralMedium('neural-medium'),
  neuralHigh('neural-high'),
  image('image');

  const ModelAsset(this.tier);
  final String tier;
  String filenameFor(String tag) => 'anti-deepseek-$tag-$tier.zip';
  String get filename => filenameFor('v2.0.0');
  ReviewStage get stage => this == image ? ReviewStage.image : ReviewStage.text;
}

final class ModelBlob {
  const ModelBlob(this.asset, this.size, this.sha256);
  final ModelAsset asset;
  final int size;
  final String sha256;

  Map<String, Object> toJson([String tag = 'v2.0.0']) => {
    'name': asset.filenameFor(tag),
    'size': size,
    'digest': 'sha256:$sha256',
  };
  static final _digest = RegExp(r'^sha256:([a-f0-9]{64})$');

  static ModelBlob? parse(Object? entry, String tag) {
    if (entry case {'name': final String name}) {
      final asset = ModelAsset.values.firstWhereOrNull(
        (a) => a.filenameFor(tag) == name,
      );
      if (asset == null) return null;
      if (entry case {'size': final int size, 'digest': final String hash}) {
        final digest = _digest.firstMatch(hash)?[1];
        if (digest != null && size > 0 && size <= 1536 * 1024 * 1024) {
          return ModelBlob(asset, size, digest);
        }
      }
      throw const FormatException('Invalid model asset');
    }
    return null;
  }
}

// Only descriptors are shipped, never the weights or a preloaded engine.
const modelBundles = <ModelAsset, ModelPackage>{
  .linearLow: ModelPackage._(
    .text,
    'v2.0.0',
    ModelBlob(
      .linearLow,
      814302,
      '24a44ea1ac076b38956f926f1e64f3dde1cb73316587f128670b5e269fe5768d',
    ),
  ),
  .linearMedium: ModelPackage._(
    .text,
    'v2.0.0',
    ModelBlob(
      .linearMedium,
      3498544,
      'e38e1a74160f2d504adeb27ae8175bd5c3f48e8bfeafcdc01e7eefca83d46ef5',
    ),
  ),
  .linearHigh: ModelPackage._(
    .text,
    'v2.0.0',
    ModelBlob(
      .linearHigh,
      9335983,
      'f38e4f921f4e964cc1f2d651ce3d6f55c26d297b92c13b3f904ebf7926fe3462',
    ),
  ),
  .neuralLite: ModelPackage._(
    .text,
    'v2.0.0',
    ModelBlob(
      .neuralLite,
      42252822,
      '04afdb79c79c3876b674d9684db39edc7dc3ca560fd82797a2852e74f748e500',
    ),
  ),
  .neuralLow: ModelPackage._(
    .text,
    'v2.0.0',
    ModelBlob(
      .neuralLow,
      89571968,
      'd6135a470ef21038dbe2c014ef4c43465c781482f150501e978d86ed6adaefff',
    ),
  ),
  .neuralMedium: ModelPackage._(
    .text,
    'v2.0.0',
    ModelBlob(
      .neuralMedium,
      381063867,
      '5895ece0e306761014375208200c2fe4444923ccde25f22467c624ff7fb583a9',
    ),
  ),
  .neuralHigh: ModelPackage._(
    .text,
    'v2.0.0',
    ModelBlob(
      .neuralHigh,
      1213122879,
      '0f0e727b13e2e4244daffdc4631c22ff43579d63652aaf4d3a7b2acb72715233',
    ),
  ),
  .image: ModelPackage._(
    .image,
    'v2.0.0',
    ModelBlob(
      .image,
      70936597,
      '2131c327fd31e8f3489921b76250cb1c3672f5d51541c9d45dd3bd0bd428c238',
    ),
  ),
};
final bundledCatalog = Map<ReviewStage, ModelPackage>.unmodifiable({
  ReviewStage.text: modelBundles[ModelAsset.neuralLite]!,
  ReviewStage.image: modelBundles[ModelAsset.image]!,
});

final class ModelPackage {
  const ModelPackage._(this.stage, this.tag, this.graph);
  final ReviewStage stage;
  final String tag;
  final ModelBlob graph;
  String get label =>
      stage == ReviewStage.text ? '$tag · ${graph.asset.tier}' : tag;
  int get bytes => graph.size;
  List<ModelBlob> get files => [graph];

  static final _stable = RegExp(
    r'^v?([0-9]{1,9})\.([0-9]{1,9})\.([0-9]{1,9})$',
  );

  bool newerThan(ModelPackage other) {
    final a = _stable.firstMatch(tag)!;
    final b = _stable.firstMatch(other.tag)!;
    for (var i = 1; i <= 3; i++) {
      final order = int.parse(a[i]!).compareTo(int.parse(b[i]!));
      if (order != 0) return order > 0;
    }
    return false;
  }

  bool sameWeights(ModelPackage other) =>
      stage == other.stage &&
      graph.sha256 == other.graph.sha256 &&
      graph.size == other.graph.size;

  static Map<ReviewStage, ModelPackage> fromRelease(Object? data) {
    final packs = parseBundles(data);
    return {
      for (final pack in packs.values) pack.stage: pack,
      ReviewStage.text: ?packs[ModelAsset.neuralLite],
    };
  }

  static Map<ModelAsset, ModelPackage> parseBundles(Object? data) {
    if (data case Map<String, dynamic> release) {
      final tag = release['tag_name'];
      final entries = release['assets'];
      if (tag is String &&
          _stable.hasMatch(tag) &&
          entries is List<Object?> &&
          release['draft'] != true &&
          release['prerelease'] != true) {
        final files = <ModelAsset, ModelBlob>{};
        for (final entry in entries) {
          final blob = ModelBlob.parse(entry, tag);
          if (blob == null) continue;
          if (files.containsKey(blob.asset)) {
            throw const FormatException('Duplicate model');
          }
          files[blob.asset] = blob;
        }
        if (files.isNotEmpty) {
          return {
            for (final blob in files.values)
              blob.asset: ModelPackage._(blob.asset.stage, tag, blob),
          };
        }
      }
    }
    throw const FormatException('Unsupported model release');
  }

  Map<String, Object> toJson() => {
    'tag_name': tag,
    'assets': [for (final f in files) f.toJson(tag)],
  };
}

typedef InstalledModel = ({
  ModelPackage package,
  String graph,
});
