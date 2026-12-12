import 'dart:convert';
import 'dart:io';

// The pinned image cache uses an int64 literal which dart2js cannot parse.
// Build against a private copy and restore pub's package map afterwards.
Future<void> main(List<String> args) async {
  final config = File('.dart_tool/package_config.json');
  final before = config.readAsStringSync();
  final map = jsonDecode(before) as Map;
  final cache = (map['packages'] as List).singleWhere(
    (p) => p['name'] == 'cached_network_image_ce',
  );
  final root = Directory.fromUri(config.absolute.uri.resolve(cache['rootUri']))
      .uri;
  final source = Directory.fromUri(root.resolve('lib/'));
  final temp = Directory('.dart_tool').createTempSync('web_cache_');
  final patched = temp.absolute.uri;
  for (final file in source.listSync(recursive: true).whereType<File>()) {
    final relative = file.uri.path.substring(root.path.length);
    final target = File.fromUri(patched.resolve(relative));
    target.parent.createSync(recursive: true);
    file.copySync(target.path);
  }
  File.fromUri(root.resolve('pubspec.yaml'))
      .copySync('${temp.path}/pubspec.yaml');
  final extension = File.fromUri(
    patched.resolve('lib/src/cache/extension.dart'),
  );
  final original = extension.readAsStringSync();
  if (original.contains('0xcbf29ce484222325')) {
    extension.writeAsStringSync(
      original
          .replaceFirst(
            'var hash = 0xcbf29ce484222325;',
            """var hash = BigInt.parse('cbf29ce484222325', radix:16);
    final prime = BigInt.from(0x100000001b3);""",
          )
          .replaceAll(
            'hash ^= codeUnit >> 8;',
            'hash ^= BigInt.from(codeUnit >> 8);',
          )
          .replaceAll(
            'hash ^= codeUnit & 0xFF;',
            'hash ^= BigInt.from(codeUnit & 0xFF);',
          )
          .replaceAll(
            'hash *= 0x100000001b3;',
            'hash = (hash * prime).toUnsigned(64);',
          )
          .replaceAll('int get fnvHash {', 'BigInt get fnvHash {')
          .replaceFirst('return hash;', 'return hash.toSigned(64);'),
    );
  }
  cache['rootUri'] = patched.toString();
  final during = jsonEncode(map);
  try {
    config.writeAsStringSync(during);
    final flutter = File.fromUri(
      File(Platform.resolvedExecutable).parent.parent.parent.parent.uri
          .resolve(Platform.isWindows ? 'flutter.bat' : 'flutter'),
    );
    final child = await Process.start(
      flutter.path,
      args.contains('--test')
          ? [
              'test',
              '--no-pub',
              '--platform',
              'chrome',
              ...args.where((a) => a != '--test'),
            ]
          : ['build', 'web', '--no-pub', '--no-web-resources-cdn', ...args],
      mode: ProcessStartMode.inheritStdio,
      runInShell: Platform.isWindows,
    );
    exitCode = await child.exitCode;
  } finally {
    if (config.readAsStringSync() == during) config.writeAsStringSync(before);
    temp.deleteSync(recursive: true);
  }
}
