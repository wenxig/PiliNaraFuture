import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:code_assets/code_assets.dart';
import 'package:crypto/crypto.dart';
import 'package:hooks/hooks.dart';

/// Official CPU runtimes only. The Rust crate uses API 19 on every target.
/// Apple's minimum deployment versions rule out the newer desktop binaries.
typedef _Runtime = ({String url, String digest, String member});

_Runtime _release(
  String target,
  String digest,
  String member, {
  String version = '1.23.2',
}) => (
  url:
      'https://github.com/microsoft/onnxruntime/releases/download/v$version/onnxruntime-$target-$version.${target.startsWith('win-') ? 'zip' : 'tgz'}',
  digest: digest,
  member: member,
);

_Runtime _source(CodeConfig config) {
  final arch = config.targetArchitecture;
  switch (config.targetOS) {
    case OS.android:
      final abi = switch (arch) {
        Architecture.arm64 => 'arm64-v8a',
        Architecture.x64 => 'x86_64',
        Architecture.arm => 'armeabi-v7a',
        _ => throw UnsupportedError('Unsupported Android ABI $arch'),
      };
      return (
        url: 'https://repo.maven.apache.org/maven2/com/microsoft/onnxruntime/onnxruntime-android/1.23.2/onnxruntime-android-1.23.2.aar',
        digest:
            '82048d1f462218adae4ba76477089ab0ba76093d84f733540066db1a8ba6b827',
        member: 'jni/$abi/libonnxruntime.so',
      );
    case OS.macOS:
      return _release(
        'osx-universal2',
        'b0289ddbc32f76e5d385abc7b74cc7c2c51cdf2285b7d118bf9d71206e5aee3a',
        'lib/libonnxruntime.1.19.2.dylib',
        version: '1.19.2',
      );
    case OS.iOS:
      return (
        url: 'https://api.nuget.org/v3-flatcontainer/microsoft.ml.onnxruntime/1.20.1/microsoft.ml.onnxruntime.1.20.1.nupkg',
        digest:
            '9c32108e9a1c78b090a95c2a219f244dd5f067d4caf68fb0f967103f3f20839c',
        member: 'runtimes/ios/native/onnxruntime.xcframework.zip',
      );
    case OS.linux:
      const member = 'lib/libonnxruntime.so.1.23.2';
      return arch == Architecture.arm64
          ? _release(
              'linux-aarch64',
              '7c63c73560ed76b1fac6cff8204ffe34fe180e70d6582b5332ec094810241e5c',
              member,
            )
          : _release(
              'linux-x64',
              '1fa4dcaef22f6f7d5cd81b28c2800414350c10116f5fdd46a2160082551c5f9b',
              member,
            );
    case OS.windows:
      return _release(
        'win-x64',
        '0b38df9af21834e41e73d602d90db5cb06dbd1ca618948b8f1d66d607ac9f3cd',
        'lib/onnxruntime.dll',
      );
    default:
      throw UnsupportedError('No ONNX Runtime for ${config.targetOS}');
  }
}

Future<void> _run(String command, List<String> args) async {
  final result = await Process.run(command, args);
  if (result.exitCode != 0) {
    throw ProcessException(
      command,
      args,
      result.stderr.toString(),
      result.exitCode,
    );
  }
}

Future<File> _archive(BuildInput input, _Runtime source) async {
  final file = File.fromUri(
    input.outputDirectoryShared.resolve('onnx-${source.digest}'),
  );
  Future<bool> valid(File candidate) async =>
      (await sha256.bind(candidate.openRead()).first).toString() ==
      source.digest;
  if (file.existsSync() && await valid(file)) return file;
  // Concurrent Android ABI builds may share this archive. Never expose a
  // partial file to another hook or replace a freshly verified peer download.
  final partial = File.fromUri(input.outputDirectory.resolve('onnx-$pid.part'));
  try {
    await _run('curl', [
      '--fail',
      '--silent',
      '--show-error',
      '--location',
      '--connect-timeout',
      '20',
      '--max-time',
      '720',
      '--retry',
      '3',
      '--output',
      partial.path,
      source.url,
    ]);
    if (!await valid(partial)) {
      throw const FormatException('Invalid ONNX Runtime digest');
    }
    if (!file.existsSync() || !await valid(file)) {
      await partial.rename(file.path);
    }
  } finally {
    if (partial.existsSync()) await partial.delete();
  }
  return file;
}

Uint8List _read(File file, _Runtime source) {
  if (source.url.endsWith('.tgz')) {
    final tar = TarDecoder().decodeBytes(
      const GZipDecoder().decodeBytes(file.readAsBytesSync()),
    );
    return tar.singleWhere((f) => f.name.endsWith('/${source.member}')).content;
  }
  final stream = InputFileStream(file.path);
  try {
    final archive = ZipDecoder().decodeStream(stream);
    return archive
        .singleWhere(
          (f) =>
              f.name == source.member || f.name.endsWith('/${source.member}'),
        )
        .content;
  } finally {
    stream.closeSync();
  }
}

Future<Uri> runtime(BuildInput input) async {
  final code = input.config.code;
  final os = code.targetOS;
  final dir = input.outputDirectory;
  final source = _source(code);
  final payload = _read(await _archive(input, source), source);
  final library = File.fromUri(dir.resolve(os.dylibFileName('onnxruntime')));
  final arch = code.targetArchitecture == Architecture.x64 ? 'x86_64' : 'arm64';
  if (os == OS.iOS) {
    final simulator = code.iOS.targetSdk == IOSSdk.iPhoneSimulator;
    final slice = simulator ? 'ios-arm64_x86_64-simulator' : 'ios-arm64';
    final framework = ZipDecoder().decodeBytes(payload);
    final archive = File.fromUri(dir.resolve('onnxruntime.a'));
    await archive.writeAsBytes(
      framework
          .singleWhere(
            (e) =>
                e.name ==
                'onnxruntime.xcframework/$slice/onnxruntime.framework/onnxruntime',
          )
          .content,
    );
    final v = code.iOS.deploymentVersion;
    final target =
        '$arch-apple-ios${v.major}.${v.minor}.${v.patch}${simulator ? '-simulator' : ''}';
    await _run('xcrun', [
      '--sdk',
      simulator ? 'iphonesimulator' : 'iphoneos',
      'clang++',
      '-dynamiclib',
      '-target',
      target,
      '-Wl,-u,_OrtGetApiBase',
      archive.path,
      '-framework',
      'Foundation',
      '-framework',
      'CoreML',
      '-framework',
      'Accelerate',
      '-o',
      library.path,
    ]);
  } else if (os == OS.macOS) {
    final universal = File.fromUri(dir.resolve('universal.dylib'));
    await universal.writeAsBytes(payload);
    await _run('xcrun', [
      'lipo',
      universal.path,
      '-thin',
      arch,
      '-output',
      library.path,
    ]);
  } else {
    await library.writeAsBytes(payload);
  }
  return library.uri;
}
