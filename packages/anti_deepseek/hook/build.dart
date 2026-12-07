import 'dart:io';

import 'package:archive/archive.dart';
import 'package:code_assets/code_assets.dart';
import 'package:crypto/crypto.dart';
import 'package:hooks/hooks.dart';

const checksums = {
  'android-arm64-v8a':
      '5cfa79be993832688d03b8f25de22d40aadbdf107f09d0b36b5bb188e8cc248a',
  'android-x86_64':
      '895e21ced6a8991c7de5d7934412d75e9bfdc733195670dca1c2efab5caa18ac',
  'ios': '51c1a355c5f11479c324772d7401afa6151788ee836622e24db1614d3bdc7f23',
  'linux-arm64':
      '9f87fca2271314beb33b52f9b5a1d160367ee3735bbe3b4870058eaea8464900',
  'linux-x86_64':
      '19c9443cde61db38ed938f16b39d1f8b2850c6c1ac394436540d8d5c2284491a',
  'macos-arm64':
      '282e184efb2a514d941d8ea94fdd6c200fd21b75c908c8abb17d668f53a1ecc0',
  'macos-x86_64':
      '06e55ad4c664d85026c70d83a72b3fd5c781bd37424a653f0e406626587a6298',
  'windows-x86_64':
      '998b18fac708cf7996da34d593db302c2d791e3266850071b33ab1251b763681',
};

Future<void> run(String executable, List<String> arguments) async {
  final result = await Process.run(executable, arguments);
  if (result.exitCode != 0) {
    throw ProcessException(
      executable,
      arguments,
      result.stderr.toString(),
      result.exitCode,
    );
  }
}

void main(List<String> args) => build(args, (input, output) async {
  if (!input.config.buildCodeAssets) return;
  final config = input.config.code;
  final os = config.targetOS;
  final arch = config.targetArchitecture == Architecture.x64
      ? 'x86_64'
      : config.targetArchitecture.name;
  final target = os == OS.iOS
      ? 'ios'
      : '${os.name.toLowerCase()}-${os == OS.android && arch == 'arm64' ? 'arm64-v8a' : arch}';
  final digest = checksums[target];
  if (digest == null) return; // Upstream has no binary for this ABI.
  final extension = os == OS.windows ? 'zip' : 'tar.gz';
  final name = 'anti-deepseek-$target.$extension';
  final dir = input.outputDirectory;
  final archive = File.fromUri(dir.resolve(name));
  if (!archive.existsSync() ||
      (await sha256.bind(archive.openRead()).first).toString() != digest) {
    await run('curl', [
      '--fail',
      '--location',
      '--silent',
      '--show-error',
      '--retry',
      '2',
      '--connect-timeout',
      '15',
      '--output',
      archive.path,
      'https://github.com/wenxig/anti-deepseek/releases/download/v1.0.0/$name',
    ]);
    if ((await sha256.bind(archive.openRead()).first).toString() != digest) {
      throw StateError('Invalid SHA-256: $name');
    }
  }
  final bytes = await archive.readAsBytes();
  final files = os == OS.windows
      ? ZipDecoder().decodeBytes(bytes)
      : TarDecoder().decodeBytes(const GZipDecoder().decodeBytes(bytes));
  final libName = os.dylibFileName('anti_deepseek');
  final library = File.fromUri(dir.resolve(libName));
  if (os == OS.iOS) {
    final simulator = config.iOS.targetSdk == IOSSdk.iPhoneSimulator;
    final filename = simulator ? 'libsim.a' : 'libanti_deepseek.a';
    final object = File.fromUri(dir.resolve(filename));
    await object.writeAsBytes(
      files.singleWhere((e) => e.name.endsWith('/$filename')).content,
    );
    final version = config.iOS.deploymentVersion;
    final targetTriple =
        '$arch-apple-ios${version.major}.${version.minor}.${version.patch}${simulator ? '-simulator' : ''}';
    await run('xcrun', [
      '--sdk',
      simulator ? 'iphonesimulator' : 'iphoneos',
      'clang',
      '-target',
      targetTriple,
      '-dynamiclib',
      '-Wl,-u,_ad_text',
      '-Wl,-u,_ad_username',
      '-Wl,-u,_ad_string_free',
      '-Wl,-u,_ad_image_open',
      '-Wl,-u,_ad_image_predict',
      '-Wl,-u,_ad_image_close',
      object.path,
      '-o',
      library.path,
    ]);
  } else {
    await library.writeAsBytes(
      files.singleWhere((e) => e.name.split('/').last == libName).content,
    );
  }
  output.assets.code.add(
    CodeAsset(
      package: input.packageName,
      name: 'anti_deepseek.dart',
      linkMode: DynamicLoadingBundled(),
      file: library.uri,
    ),
  );
});
