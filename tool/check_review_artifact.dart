// Check the final package, including files left by incremental native builds.
// A clean Flutter asset manifest alone cannot rule out a stale framework.
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as path;

import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';

const _bridge = 'package:anti_deepseek/anti_deepseek.dart';
const _runtime = 'package:anti_deepseek/src/runtime.dart';
const _abis = {
  'arm64-v8a': 'android_arm64',
  'armeabi-v7a': 'android_arm',
  'x86_64': 'android_x64',
};
const _manifest = 'NativeAssetsManifest.json';

final _weightFiles = {for (final asset in ModelAsset.values) asset.filename};

bool isReviewWeight(String name) {
  final leaf = path.posix.basename(name).toLowerCase();
  return leaf == 'username-features.json' ||
      (leaf.startsWith('anti-deepseek-v') && leaf.endsWith('.zip')) ||
      _weightFiles.contains(leaf) ||
      const {
        '.onnx',
        '.ort',
        '.npz',
        '.safetensors',
        '.tflite',
      }.contains(path.posix.extension(leaf)) ||
      name.contains('anti_deepseek/') &&
          const {'text-personas.json', 'style.json'}.contains(leaf);
}

String _stem(String filename) => path.posix
    .basenameWithoutExtension(
      filename.replaceAll('\\', '/'),
    )
    .replaceFirst(RegExp('^lib'), '');

void checkContents(
  String target,
  Iterable<String> entries,
  List<int> Function(String) read,
) {
  final files = entries.toSet();
  for (final entry in files) {
    final lower = entry.toLowerCase();
    if (isReviewWeight(entry) ||
        lower.contains('anti_deepseek.framework/') ||
        _stem(lower) == 'anti_deepseek') {
      throw StateError('Unexpected review payload: $entry');
    }
  }
  if (target == 'web') {
    if (!files.contains('main.dart.js')) {
      throw StateError('Flutter Web bundle missing');
    }
    return;
  }
  final manifests = files.where((f) => path.posix.basename(f) == _manifest);
  if (manifests.length != 1) throw StateError('Expected one $_manifest');
  final data =
      jsonDecode(utf8.decode(read(manifests.single))) as Map<String, dynamic>;
  final assets = data['native-assets'] as Map<String, dynamic>;
  final platforms = assets.keys
      .where((key) => key.startsWith('${target}_'))
      .toSet();
  if (platforms.isEmpty) throw StateError('Missing $target native manifest');
  void verify(String key, String directory) {
    final configuration = assets[key];
    if (configuration is! Map<String, dynamic>) {
      throw StateError('Missing $key native assets');
    }
    for (final (id, name) in [
      (_bridge, 'pili_review'),
      (_runtime, 'onnxruntime'),
    ]) {
      final binding = configuration[id];
      if (binding is! List<Object?> ||
          binding.length != 2 ||
          binding[1] is! String ||
          _stem(binding[1] as String) != name) {
        throw StateError('Unexpected $key binding for $id');
      }
      final filename = path.posix.basename(
        (binding[1] as String).replaceAll('\\', '/'),
      );
      if (!files.any(
        (f) => f.startsWith(directory) && path.posix.basename(f) == filename,
      )) {
        throw StateError('Missing $key runtime file $filename');
      }
    }
  }

  if (target == 'android') {
    // A split APK may also list the *other* architectures in its manifest.
    final abis = _abis.keys.where(
      (abi) => files.contains('lib/$abi/libapp.so'),
    );
    if (abis.isEmpty) throw StateError('Flutter application library missing');
    for (final abi in abis) {
      verify(_abis[abi]!, 'lib/$abi/');
    }
  } else {
    for (final key in platforms) {
      verify(key, '');
    }
  }
}

void checkArtifact(String target, String input) {
  if (target == 'android') {
    final stream = InputFileStream(input);
    try {
      final entries = ZipDecoder().decodeStream(stream);
      checkContents(
        target,
        entries.map((file) => file.name),
        (name) => entries.findFile(name)!.content,
      );
    } finally {
      stream.closeSync();
    }
  } else {
    final directory = Directory(input);
    final files = <String, File>{
      for (final entity
          in directory
              .listSync(recursive: true, followLinks: false)
              .whereType<File>())
        path.toUri(path.relative(entity.path, from: input)).path: entity,
    };
    checkContents(target, files.keys, (name) => files[name]!.readAsBytesSync());
  }
  stdout.writeln('Review payload verified: $input');
}

List<String> _outputs(String target) => switch (target) {
  'android' => [
    for (final abi in _abis.keys)
      'build/app/outputs/flutter-apk/app-$abi-release.apk',
  ],
  'ios' => ['build/ios/iphoneos/PiliNaraFuture.app'],
  'macos' => ['build/macos/Build/Products/Release/PiliNaraFuture.app'],
  'linux' => [
    for (final arch in ['x64', 'arm64'])
      if (Directory('build/linux/$arch/release/bundle').existsSync())
        'build/linux/$arch/release/bundle',
  ],
  'windows' => ['build/windows/x64/runner/Release'],
  _ => throw ArgumentError('Provide an explicit output for $target'),
};

void main(List<String> args) {
  final target = args.first;
  final inputs = args.length == 1 ? _outputs(target) : args.skip(1);
  if (inputs.isEmpty) throw StateError('No $target build outputs');
  try {
    for (final output in inputs) {
      checkArtifact(target, output);
    }
  } on StateError catch (error) {
    stderr.writeln(error.message);
    exitCode = 1;
  }
}
