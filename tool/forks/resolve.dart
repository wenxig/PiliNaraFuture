import 'dart:convert';
import 'dart:io';

bool matchesPackage(String spec, String name) =>
    const LineSplitter().convert(spec).firstOrNull == 'name: $name';

typedef Fork = ({
  String sha,
  String base,
  String repo,
  String path,
  String package,
});

Map<String, Fork> pins() {
  final entries = jsonDecode(
    File('tool/forks/lock.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  return entries.map((key, value) {
    final fields = value as Map<String, dynamic>;
    return MapEntry(key, (
      sha: fields['sha'] as String,
      base: fields['base'] as String,
      repo: fields['repo'] as String,
      path: fields['path'] as String,
      package: fields['package'] as String,
    ));
  });
}

List<String> branches(String target) {
  final variant = target == 'android' || target == 'ios' ? target : 'common';
  return [
    'framework-$variant',
    'material-$variant',
    if (target == 'ios') ...['cupertino-ios', 'device-ios'],
    if (target == 'web') 'cache-web',
  ];
}

// Keep the stock engine and tooling. Fetch only the Dart framework package
// and selected plugins, without cloning SDK history into the Pub cache.
Directory checkout(Fork pin, bool offline) {
  final sha = pin.sha;
  final path = pin.path;
  final repo = pin.repo;
  if (!RegExp(r'^[0-9a-f]{40}$').hasMatch(sha) ||
      !RegExp(r'^wenxig/pilinara-[a-z-]+$').hasMatch(repo) ||
      !RegExp(r'^[a-z_]+(/[a-z_]+)*$').hasMatch(path)) {
    throw FormatException('Invalid fork pin for $repo');
  }
  final root = Directory('.dart_tool/pili-forks')..createSync(recursive: true);
  final dir = Directory('${root.path}/$sha');
  String git(Directory cwd, List<String> args) {
    final result = Process.runSync('git', args, workingDirectory: cwd.path);
    if (result.exitCode != 0) {
      throw ProcessException(
        'git',
        args,
        result.stderr as String,
        result.exitCode,
      );
    }
    return result.stdout.toString().trim();
  }

  if (!dir.existsSync()) {
    if (offline) {
      throw StateError('Missing $repo@$sha. Run once without --offline.');
    }
    final temp = root.createTempSync('fetch-');
    try {
      stdout.writeln('Fetching $repo@$sha');
      git(temp, ['init', '-q']);
      git(temp, ['config', 'core.autocrlf', 'false']);
      git(temp, ['config', 'core.eol', 'lf']);
      git(temp, ['remote', 'add', 'origin', 'https://github.com/$repo.git']);
      git(temp, ['config', 'remote.origin.promisor', 'true']);
      git(temp, ['config', 'remote.origin.partialclonefilter', 'blob:none']);
      git(temp, [
        'fetch',
        '--no-tags',
        '--depth=1',
        '--filter=blob:none',
        'origin',
        sha,
      ]);
      git(temp, [
        'sparse-checkout',
        'set',
        '--no-cone',
        '/$path/lib/',
        '/$path/pubspec.yaml',
        '/$path/LICENSE',
        if (pin.package == 'device_info_plus') '/$path/ios/',
        if (pin.package == 'cached_network_image_ce')
          '/cached_network_image_platform_interface/',
      ]);
      git(temp, ['checkout', '--detach', '--quiet', sha]);
      try {
        temp.renameSync(dir.path);
      } on FileSystemException {
        if (!dir.existsSync()) {
          rethrow; // Another target completed the same fetch.
        }
      }
    } finally {
      if (temp.existsSync()) temp.deleteSync(recursive: true);
    }
  }
  final pkg = Directory('${dir.path}/$path');
  if (git(dir, ['rev-parse', 'HEAD']) != sha) {
    throw StateError('Unexpected commit in ${dir.path}, expected $sha');
  }
  final status = git(dir, ['status', '--porcelain', '--ignored']);
  if (status.isNotEmpty) {
    throw StateError('Modified checkout ${dir.path}: $status');
  }
  if (!File('${pkg.path}/LICENSE').existsSync()) {
    throw StateError('Missing LICENSE in ${pkg.path}');
  }
  final spec = File('${pkg.path}/pubspec.yaml').readAsStringSync();
  if (!matchesPackage(spec, pin.package)) {
    throw StateError("Expected package ${pin.package} in ${pkg.path}");
  }
  return pkg;
}

Map<String, Directory> resolve(String target, {required bool offline}) {
  final lock = pins();
  return {
    for (final branch in branches(target))
      lock[branch]!.package: checkout(lock[branch]!, offline),
  };
}
