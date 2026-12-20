import 'dart:convert';
import 'dart:io';

import 'build.dart' as build;

void check(bool valid, String message) {
  if (!valid) throw StateError(message);
}

void main() {
  final spec = File('pubspec.yaml').readAsStringSync().replaceAll('\r\n', '\n');
  final flutter = jsonDecode(File('.fvmrc').readAsStringSync())['flutter'];
  check(
    flutter == build.versions['flutter'] &&
        spec.contains('  flutter: $flutter\n'),
    'Flutter versions differ',
  );
  const release = '2.4.0-next.4';
  for (final target in build.targets) {
    final numeric = {
      'ios',
      'macos',
      'windows',
      'windows-NewLibmpv',
    }.contains(target);
    final version = '${build.nativeVersion(target, release)}+42';
    final generated = build.variantSpec(spec, target, version);
    check(
      build.field(generated, 'version') == "${numeric ? '2.4.0' : release}+42",
      '$target version',
    );
    check(
      generated.contains('gt3_flutter_plugin:') == (target == 'ios'),
      '$target captcha',
    );
    check(
      build.newMpv.allMatches(generated).length ==
          (target == 'windows-NewLibmpv' ? 7 : 0),
      '$target media-kit',
    );
  }
  final root = Directory.systemTemp.createTempSync('pili-build-');
  try {
    final packages = <Map<String, String>>[];
    for (final entry in build.versions.entries) {
      final pkg = Directory('${root.path}/upstream/${entry.key}');
      Directory('${pkg.path}/lib').createSync(recursive: true);
      File('${pkg.path}/pubspec.yaml')
          .writeAsStringSync('version: ${entry.value}\n');
      packages.add({'name': entry.key, 'rootUri': pkg.uri.toString()});
    }
    Directory('${root.path}/upstream/device_info_plus/ios').createSync();
    final sibling = Directory(
      '${root.path}/upstream/cached_network_image_platform_interface',
    );
    Directory('${sibling.path}/lib').createSync(recursive: true);
    File('${sibling.path}/pubspec.yaml')
        .writeAsStringSync('name: cached_network_image_platform_interface_ce');
    packages.add({
      'name': 'cached_network_image_platform_interface_ce',
      'rootUri': sibling.uri.toString(),
    });
    for (final target in build.targets) {
      final cwd = '${root.path}/$target';
      Directory('$cwd/.dart_tool').createSync(recursive: true);
      File('$cwd/.dart_tool/package_config.json')
          .writeAsStringSync(jsonEncode({'packages': packages}));
      File('$cwd/pubspec.yaml').writeAsStringSync(spec);
      File('pubspec.lock').copySync('$cwd/pubspec.lock');
      build.installForks(cwd, target);
      check(
        File('$cwd/vendor/cached_network_image_ce/lib/src/cache/extension.dart')
                .existsSync() ==
            (target == 'web'),
        '$target cache',
      );
      String source(String name) =>
          File('$cwd/vendor/$name').readAsStringSync();
      check(
        source('flutter/lib/src/widgets/routes.dart').contains('gesturePop') ==
            (target == 'ios'),
        '$target pop',
      );
      check(
        source('flutter/lib/src/widgets/scrollable.dart')
                .contains('isDyAllowed') ==
            (target == 'ios' || target == 'android'),
        '$target scroll',
      );
      check(
        source('material_ui/lib/src/bottom_sheet.dart').contains(
              '..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)',
            ) ==
            (target == 'android'),
        '$target sheet',
      );
      check(
        source('cupertino_ui/lib/src/route.dart')
                .contains('popGestureEnabled_') ==
            (target == 'ios'),
        '$target route',
      );
      check(
        File('$cwd/pubspec.yaml')
            .readAsStringSync()
            .contains('path: vendor/flutter'),
        '$target local framework',
      );
    }
    check(
      Directory('${root.path}/upstream/flutter/lib').listSync().isEmpty,
      'Upstream modified',
    );
  } finally {
    root.deleteSync(recursive: true);
  }
  stdout.writeln('Build configuration checks passed.');
}
