import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/check_review_artifact.dart';

void main() {
  const manifest = 'assets/flutter_assets/NativeAssetsManifest.json';
  void check(
    String platform,
    Map<String, String> archs,
    List<String> files, {
    bool old = false,
  }) {
    final bytes = utf8.encode(
      jsonEncode({
        'native-assets': {
          for (final arch in archs.entries)
            arch.key: {
              'package:anti_deepseek/anti_deepseek.dart': [
                'absolute',
                old
                    ? 'libanti_deepseek.so'
                    : arch.value.replaceAll('model', 'pili_review'),
              ],
              'package:anti_deepseek/src/runtime.dart': [
                'absolute',
                arch.value.replaceAll('model', 'onnxruntime'),
              ],
            },
        },
      }),
    );
    checkContents(platform, [manifest, ...files], (name) => bytes);
  }

  test('split APKs require a matching pair for every included app ABI', () {
    const abis = {
      'android_arm': 'libmodel.so',
      'android_arm64': 'libmodel.so',
    };
    const arm = [
      'lib/armeabi-v7a/libapp.so',
      'lib/armeabi-v7a/libpili_review.so',
      'lib/armeabi-v7a/libonnxruntime.so',
    ];
    check('android', abis, arm);
    expect(
      () => check('android', abis, [...arm, 'lib/arm64-v8a/libapp.so']),
      throwsStateError,
    );
    expect(() => check('android', abis, arm, old: true), throwsStateError);
    expect(
      () =>
          check('android', abis, [...arm, 'lib/arm64-v8a/libanti_deepseek.so']),
      throwsStateError,
    );
  });
  test('stale Apple frameworks fail a clean manifest', () {
    const archs = {
      'macos_arm64': '@rpath/model.framework/model',
      'macos_x64': '@rpath/model.framework/model',
    };
    const files = [
      'Contents/Frameworks/pili_review.framework/Versions/A/pili_review',
      'Contents/Frameworks/onnxruntime.framework/Versions/A/onnxruntime',
    ];
    check('macos', archs, files);
    expect(
      () => check('macos', archs, [
        ...files,
        'Contents/Frameworks/anti_deepseek.framework/Versions/A/anti_deepseek',
      ]),
      throwsStateError,
    );
    expect(
      () => check('macos', archs, files.take(1).toList()),
      throwsStateError,
    );
  });
  test('Windows, Linux and iOS naming and Web without native assets', () {
    check(
      'windows',
      {'windows_x64': 'model.dll'},
      ['pili_review.dll', 'onnxruntime.dll'],
    );
    check(
      'linux',
      {'linux_arm64': 'libmodel.so'},
      ['lib/libpili_review.so', 'lib/libonnxruntime.so'],
    );
    check(
      'ios',
      {'ios_arm64': '@rpath/model.framework/model'},
      [
        'Frameworks/pili_review.framework/pili_review',
        'Frameworks/onnxruntime.framework/onnxruntime',
      ],
    );
    checkContents('web', [
      'main.dart.js',
    ], (_) => fail('web has no native manifest'));
    expect(
      () => checkContents('web', [
        'main.dart.js',
        'assets/hidden.ONNX',
      ], (_) => []),
      throwsStateError,
    );
    for (final asset in [
      'model.ort',
      'weights.npz',
      'username-features.json',
      'packages/anti_deepseek/style.json',
      'model.safetensors',
    ]) {
      expect(isReviewWeight(asset), isTrue);
    }
    expect(isReviewWeight('css/style.json'), isFalse);
  });
}
