import 'dart:io';

import 'package:anti_deepseek/version.dart';
import 'package:archive/archive.dart';
import 'package:code_assets/code_assets.dart';
import 'package:crypto/crypto.dart';
import 'package:hooks/hooks.dart';

const checksums = {
  'android-arm64-v8a':
      '08a019df878c88dea1dfc3b8c186d86dbb0a4db4b586c4a55a3f2c4c656a924b',
  'android-x86_64':
      'e533d842f62c579754c0dc48df55ad2d23b822e5ab81cb3243f702c00484d7c8',
  'ios': 'e63a614fa4eade419e9813918043cdc212673d36b9d198ccb43fd3d20855a50c',
  'linux-arm64':
      'b4a75b604dae8a2f8e381e36722f12375cb3660143ad4c6b21cfccdb7c283a48',
  'linux-x86_64':
      'da9db9f3b1a131c976534336a02ab55ca652b16ac707cc8cfaabfce613245147',
  'macos-arm64':
      'da1539cd84676be1cf60c6126f564bfc307a99a79146f27967a445574808a113',
  'macos-x86_64':
      '9b031b36714ebcb9c29274d2add8a31f49c2a2283e9260a8e6e29d2076c99e8c',
  'windows-x86_64':
      '9e536288f022c8f331e6fee73059776bab83d93af3c3b0ad16eca5c93599649d',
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
      'https://github.com/wenxig/anti-deepseek/releases/download/$antiDeepSeekVersion/$name',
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
