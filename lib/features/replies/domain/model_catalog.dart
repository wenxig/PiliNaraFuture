import 'package:collection/collection.dart';

import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

/// Paths and download URLs come from this allowlist, never from a release or backup.
enum ModelAsset {
  named('compact-username.onnx'),
  compact('compact.onnx'),
  personas('text-personas.onnx'),
  sequence('sequence.onnx'),
  names('username-tree.onnx'),
  features('username-features.json'),
  encoder('image-clip-encoder.onnx'),
  classifier('classifier.npz'),
  imageHead('image-classifier.npz');

  const ModelAsset(this.filename);
  final String filename;
  bool get sidecar =>
      this == features || this == classifier || this == imageHead;
}

final class ModelBlob {
  const ModelBlob(this.asset, this.size, this.sha256);
  final ModelAsset asset;
  final int size;
  final String sha256;

  Map<String, Object> toJson() => {
    'name': asset.filename,
    'size': size,
    'digest': 'sha256:$sha256',
  };
  static final _digest = RegExp(r'^sha256:([a-f0-9]{64})$');

  static ModelBlob? parse(Object? entry) {
    if (entry case {'name': final String name}) {
      final asset = ModelAsset.values.firstWhereOrNull(
        (a) => a.filename == name,
      );
      if (asset == null) return null;
      if (entry case {'size': final int size, 'digest': final String hash}) {
        final digest = _digest.firstMatch(hash)?[1];
        if (digest != null &&
            size > 0 &&
            size <= (asset.sidecar ? 4 : 512) * 1024 * 1024) {
          return ModelBlob(asset, size, digest);
        }
      }
      throw const FormatException('Invalid model asset');
    }
    return null;
  }
}

// Only descriptors are shipped, never the weights or a preloaded engine.
const _head = ModelBlob(
  ModelAsset.classifier,
  14514,
  '3ef6e8779899b1087cd05f731a98daf4484b9de5fe442ee99bacf2e58c69fc22',
);
const legacyEncoder = ModelBlob(
  ModelAsset.encoder,
  89117001,
  '583fd1110a514667812fee7d684952aaf82a99b959760c8d7dca7e0ab9839299',
);
const bundledCatalog = <ReviewStage, ModelPackage>{
  .text: ModelPackage._(
    .text,
    'v1.3.0',
    ModelBlob(
      .personas,
      4709958,
      'fe3c48da94eb6fae0631d4330bcc51f05b0b108e4572fdffffc673776b27fb94',
    ),
  ),
  .username: ModelPackage._(
    .username,
    'v1.3.0',
    ModelBlob(
      .names,
      1661,
      'ce607b9d00c92ca8bdf452ae898fea27556dca963eec85e50716e8f84507dd4a',
    ),
    ModelBlob(
      .features,
      162,
      'd6d39a34635986edcad8f127e0750f31d638f4242dbb6748bc6b372d2889a45b',
    ),
  ),
  .image: ModelPackage._(.image, 'v1.3.0', legacyEncoder, _head),
};

final class ModelPackage {
  const ModelPackage._(this.stage, this.tag, this.graph, [this.sidecar]);
  final ReviewStage stage;
  final String tag;
  final ModelBlob graph;
  final ModelBlob? sidecar;
  int get bytes => graph.size + (sidecar?.size ?? 0);
  List<ModelBlob> get files => [graph, ?sidecar];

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
      graph.size == other.graph.size &&
      sidecar?.sha256 == other.sidecar?.sha256 &&
      sidecar?.size == other.sidecar?.size;

  static Map<ReviewStage, ModelPackage> fromRelease(Object? data) {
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
          final blob = ModelBlob.parse(entry);
          if (blob == null) continue;
          if (files.containsKey(blob.asset)) {
            throw const FormatException('Duplicate model');
          }
          files[blob.asset] = blob;
        }
        final catalog = <ReviewStage, ModelPackage>{};
        final text =
            files[ModelAsset.named] ??
            files[ModelAsset.compact] ??
            files[ModelAsset.personas] ??
            files[ModelAsset.sequence];
        if (text != null) {
          catalog[ReviewStage.text] = ModelPackage._(.text, tag, text);
        }
        if ((files[ModelAsset.names], files[ModelAsset.features]) case (
          final tree?,
          final vocab?,
        )) {
          catalog[ReviewStage.username] = ModelPackage._(
            .username,
            tag,
            tree,
            vocab,
          );
        }
        if (files[ModelAsset.encoder] case final encoder?) {
          final head =
              files[ModelAsset.imageHead] ??
              files[ModelAsset.classifier] ??
              (encoder.sha256 == legacyEncoder.sha256 &&
                      encoder.size == legacyEncoder.size
                  ? _head
                  : null);
          if (head != null) {
            catalog[ReviewStage.image] = ModelPackage._(
              .image,
              tag,
              encoder,
              head,
            );
          }
        }
        if (catalog.isNotEmpty) return catalog;
      }
    }
    throw const FormatException('Unsupported model release');
  }

  Map<String, Object> toJson() => {
    'tag_name': tag,
    'assets': [for (final f in files) f.toJson()],
  };

  Uri uri(ModelBlob blob) {
    // v1.3.0 embedded its image classifier. The identical weights are available
    // in the upstream repository at this commit.
    if (blob.asset == ModelAsset.classifier && blob.sha256 == _head.sha256) {
      return Uri.https(
        'raw.githubusercontent.com',
        '/wenxig/anti-deepseek/f91a463a9d8325f9560ae48da23bfb87a872b398/inference/image/classifier.npz',
      );
    }
    return Uri.https(
      'github.com',
      '/wenxig/anti-deepseek/releases/download/$tag/${blob.asset.filename}',
    );
  }
}

typedef InstalledModel = ({
  ModelPackage package,
  String graph,
  String? sidecar,
});
