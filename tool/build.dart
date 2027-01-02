import 'dart:convert';
import 'dart:io';

import 'forks/resolve.dart' as forks;

const targets = {
  'android',
  'ios',
  'web',
  'linux',
  'macos',
  'windows',
};
String get flutterVersion =>
    jsonDecode(File('.fvmrc').readAsStringSync())['flutter'] as String;
String get flutterRevision => forks.pins()['framework-common']!.base;
const windowsMediaKitRef = '965529ec4954a8915ea96e1bc4a7684d8cf520bd';
const usage = '''
dart tool/build.dart all
dart tool/build.dart <android|ios|web|linux|macos|windows>
                     [--offline] [--prepare | --test [test/path.dart]]
''';

String git(List<String> args) {
  final result = Process.runSync('git', args, stdoutEncoding: utf8);
  if (result.exitCode != 0) throw StateError(result.stderr as String);
  return result.stdout as String;
}

Future<void> run(String command, List<String> args, {String? cwd}) async {
  final child = await Process.start(
    command,
    args,
    workingDirectory: cwd,
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows && command.endsWith('.bat'),
    environment: {'PILI_ANDROID_ROOT': Directory('android').absolute.path},
  );
  final code = await child.exitCode;
  if (code != 0) throw ProcessException(command, args, 'Build failed', code);
}

Future<void> dispatch() async {
  final branch = git(['branch', '--show-current']).trim();
  if (!{'main', 'next'}.contains(branch) ||
      git(['status', '--porcelain']).isNotEmpty) {
    throw StateError('全平台构建需要干净且已推送的 main 或 next 分支');
  }
  final url = git(['remote', 'get-url', 'origin']).trim();
  final repo = RegExp(
    r'^(?:https://github\.com/|git@github\.com:)([\w.-]+/[\w.-]+?)(?:\.git)?$',
  ).firstMatch(url);
  if (repo == null) throw StateError('origin must point to GitHub');
  final remote = git([
    'ls-remote',
    '--exit-code',
    'origin',
    'refs/heads/$branch',
  ]);
  if (remote.split('\t').first != git(['rev-parse', 'HEAD']).trim()) {
    throw StateError('本地 HEAD 与 origin/$branch 不一致');
  }
  await run('gh', [
    'workflow',
    'run',
    'release.yaml',
    '--ref',
    branch,
    '-f',
    'build_only=true',
    '--repo',
    repo[1]!,
  ]);
}

void copyFile(File file, String path) {
  File(path).parent.createSync(recursive: true);
  file.copySync(path);
}

void copyTree(Directory source, String dest) {
  for (final file
      in source
          .listSync(recursive: true, followLinks: false)
          .whereType<File>()) {
    copyFile(file, '$dest/${file.path.substring(source.path.length + 1)}');
  }
}

String field(String yaml, String name) {
  final match = RegExp('^$name: +([^\\s]+)', multiLine: true).firstMatch(yaml);
  if (match == null) throw FormatException('Missing $name');
  return match[1]!;
}

String variantSpec(String spec, String target, String version) {
  spec = spec.replaceFirst(
    RegExp(r'^version: .*', multiLine: true),
    'version: $version',
  );
  if (target == 'ios') {
    spec = spec.replaceFirst(
      '\ndependencies:\n',
      '\ndependencies:\n  gt3_flutter_plugin: 0.1.1\n',
    );
  }
  if (target == 'windows') {
    final refs = RegExp(
      r'(url: https://github.com/Starfallan/media-kit.git\r?\n +path: [^\r\n]+\r?\n +ref: )native\b',
    );
    if (refs.allMatches(spec).length != 7) {
      throw StateError('Check media-kit dependency group');
    }
    spec = spec.replaceAllMapped(refs, (m) => '${m[1]}$windowsMediaKitRef');
  }
  return spec;
}

String nativeVersion(String target, String name) =>
    {'ios', 'macos', 'windows'}.contains(target) ? name.split('-').first : name;

Map<String, Directory> packages(String cwd) {
  final config = File('$cwd/.dart_tool/package_config.json');
  final packages =
      jsonDecode(config.readAsStringSync())['packages'] as List<Object?>;
  return {
    for (final p in packages.cast<Map<String, dynamic>>())
      p['name'] as String: Directory.fromUri(
        config.absolute.uri.resolve(p['rootUri'] as String),
      ),
  };
}

Future<void> build(String target, List<String> options) async {
  final env = Platform.environment;
  final sdk = Directory('.fvm/flutter_sdk').existsSync()
      ? Directory('.fvm/flutter_sdk').absolute
      : File(Platform.resolvedExecutable).parent.parent.parent.parent.parent;
  final flutter = '${sdk.path}/bin/flutter${Platform.isWindows ? '.bat' : ''}';
  final dart =
      '${sdk.path}/bin/cache/dart-sdk/bin/dart${Platform.isWindows ? '.exe' : ''}';
  final sdkInfo = File('${sdk.path}/bin/cache/flutter.version.json');
  if (!sdkInfo.existsSync()) await run(flutter, ['--version']);
  final info = jsonDecode(sdkInfo.readAsStringSync());
  if (info['frameworkVersion'] != flutterVersion ||
      info['frameworkRevision'] != flutterRevision) {
    throw StateError(
      "Use Flutter $flutterVersion for the framework fork",
    );
  }
  final cwd = '.dart_tool/pili/$target';
  final dir = Directory(cwd);
  if (dir.existsSync()) {
    if (!File('$cwd/.generated').existsSync()) {
      throw StateError('Unknown directory $cwd');
    }
    dir.deleteSync(recursive: true);
  }
  dir.createSync(recursive: true);
  File('$cwd/.generated').createSync();
  final inputs = git([
    'ls-files',
    '-z',
    '--cached',
    '--others',
    '--exclude-standard',
    '--',
    'lib',
    'assets',
    'hook',
    'packages/anti_deepseek',
    'packages/canvas_danmaku',
    'tool/check_architecture.dart',
    'tool/check_review_artifact.dart',
    'tool/contracts',
    'tool/performance',
    'tool/full_danmaku_benchmark.dart',
    'tool/test.sh',
    'tool/testing',
    'tool/grpc',
    'tool/media_kit_audio_filters.rb',
    'tool/prefetch_android.sh',
    'test',
    'pubspec.lock',
    'analysis_options.yaml',
    '.metadata',
    'distribute_options.yaml',
    'LICENSE',
    target,
  ]);
  for (final path in inputs.split('\u0000').where((p) => p.isNotEmpty)) {
    if (File(path).existsSync()) copyFile(File(path), '$cwd/$path');
  }
  final variant = Directory('tool/variants/$target');
  if (target == 'ios' || target == 'windows') copyTree(variant, cwd);
  final spec = File('pubspec.yaml').readAsStringSync().replaceAll('\r\n', '\n');
  final hash = git(['rev-parse', 'HEAD']).trim();
  final code = int.parse(git(['rev-list', '--count', 'HEAD']).trim());
  final base = field(spec, 'version').split(RegExp('[-+]')).first;
  final name =
      env['RELEASE_VERSION'] ??
      (target == 'android' ? '$base-${hash.substring(0, 9)}' : base);
  final dependencies = forks.resolve(
    target,
    offline: options.contains('--offline'),
  );
  final overrides = dependencies.entries
      .map(
        (entry) =>
            '  ${entry.key}:\n    path: ${jsonEncode(entry.value.absolute.path)}\n',
      )
      .join();
  final generated = variantSpec(
    spec,
    target,
    '${nativeVersion(target, name)}+$code',
  );
  File('$cwd/pubspec.yaml').writeAsStringSync(
    generated.replaceFirst(
      '\ndependency_overrides:\n',
      '\ndependency_overrides:\n$overrides',
    ),
  );

  File('$cwd/pili_release.json').writeAsStringSync(
    jsonEncode({
      'pili.name': name,
      'pili.code': code,
      'pili.hash': hash,
      'pili.time': DateTime.now().millisecondsSinceEpoch ~/ 1000,
    }),
  );
  File('$cwd/release-manifest.json').writeAsStringSync(
    jsonEncode({
      'schema_version': 1,
      'version_name': name,
      'version_code': code,
      'commit_hash': hash,
      'release_tag': env['RELEASE_VERSION'] ?? env['RELEASE_TAG'] ?? '$code',
    }),
  );
  if (env['GITHUB_ENV'] case final String file) {
    File(file)
        .writeAsStringSync('version=$name+$code\n', mode: FileMode.append);
  }
  Future<void> invoke(List<String> args) => run(flutter, args, cwd: cwd);
  await invoke(['pub', 'get', if (options.contains('--offline')) '--offline']);
  final resolved = packages(cwd);
  for (final entry in dependencies.entries) {
    if (!FileSystemEntity.identicalSync(
      entry.value.path,
      resolved[entry.key]!.path,
    )) {
      throw StateError('Pub did not resolve the pinned ${entry.key} fork');
    }
  }
  await run(dart, [
    '--packages=.dart_tool/package_config.json',
    'tool/grpc/generate.dart',
  ], cwd: cwd);
  if (target == 'android') {
    await run(dart, ['tool/check_architecture.dart'], cwd: cwd);
  }
  stdout.writeln('Prepared $cwd');
  if (options.contains('--prepare')) return;
  if (options.contains('--test')) {
    return invoke([
      'test',
      '--no-pub',
      if (target == 'web') ...['--platform', 'chrome'],
      ...options.where((o) => !o.startsWith('--')),
    ]);
  }
  if (target == 'android' && env['GITHUB_ACTIONS'] == 'true') {
    final plugin = packages(cwd)['media_kit_libs_android_video']!;
    await run('bash', ['tool/prefetch_android.sh', plugin.path], cwd: cwd);
  }
  if (target == 'windows' && env['GITHUB_ACTIONS'] == 'true') {
    await run(dart, [
      'pub',
      'global',
      'run',
      'fastforge:main',
      'package',
      '--platform',
      'windows',
      '--targets',
      'exe',
      '--flutter-build-args=dart-define-from-file=pili_release.json',
      '--skip-clean',
    ], cwd: cwd);
  } else {
    await invoke([
      'build',
      target == 'android' ? 'apk' : target,
      '--release',
      '--no-pub',
      '--dart-define-from-file=pili_release.json',
      if (target == 'android') ...[
        '--split-per-abi',
        '--target-platform',
        'android-arm,android-arm64,android-x64',
      ],
      if (target == 'ios') '--no-codesign',
      if (target == 'web') ...[
        '--no-web-resources-cdn',
        '--no-wasm-dry-run',
        '--output',
        Directory('build/web').absolute.path,
      ],
    ]);
  }
  await run(dart, [
    '--packages=.dart_tool/package_config.json',
    'tool/check_review_artifact.dart',
    target,
    if (target == 'web') Directory('build/web').absolute.path,
  ], cwd: cwd);
}

Future<void> main(List<String> args) async {
  try {
    await execute(args);
  } on StateError catch (error) {
    stderr.writeln(error.message);
    exitCode = 1;
  } on ProcessException catch (error) {
    stderr.writeln(error);
    exitCode = error.errorCode > 0 ? error.errorCode : 1;
  }
}

Future<void> execute(List<String> args) async {
  Directory.current = File.fromUri(Platform.script).parent.parent;
  if (args.length == 1 && args.first == 'all') return dispatch();
  if (args.isEmpty ||
      !targets.contains(args.first) ||
      args
          .skip(1)
          .any(
            (a) =>
                !{'--offline', '--prepare', '--test'}.contains(a) &&
                !(args.contains('--test') && a.startsWith('test/')),
          ) ||
      args.contains('--test') && args.contains('--prepare')) {
    stdout.write(usage);
    if (!args.contains('--help')) exitCode = 64;
    return;
  }
  final parent = Directory('.dart_tool/pili')..createSync(recursive: true);
  final lock = File('${parent.path}/${args.first}.lock')
      .openSync(mode: FileMode.append);
  try {
    lock.lockSync();
    await build(args.first, args.sublist(1));
  } finally {
    lock.closeSync();
  }
}
