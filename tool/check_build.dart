import 'dart:io';

import 'build.dart' as build;
import 'forks/resolve.dart' as forks;

void check(bool valid, String message) {
  if (!valid) throw StateError(message);
}

void main(List<String> args) {
  final spec = File('pubspec.yaml').readAsStringSync().replaceAll('\r\n', '\n');
  final flutter = build.flutterVersion;
  check(
    spec.contains('  flutter: $flutter\n'),
    'Flutter versions differ',
  );
  for (final eol in ['\n', '\r\n']) {
    final spec = 'name: flutter${eol}description: Flutter';
    check(
      forks.matchesPackage(spec, 'flutter'),
      'Flutter checkout line endings',
    );
    check(!forks.matchesPackage(spec, 'flut'), 'Reject partial package names');
  }
  const release = '2.4.0-next.4';
  for (final target in build.targets) {
    final variant = Directory('tool/variants/$target/lib');
    if (variant.existsSync()) {
      for (final file in variant.listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        final base = File('lib${file.path.substring(variant.path.length)}');
        check(
          base.existsSync(),
          'Missing default for platform override: ${file.path}',
        );
      }
    }
    final numeric = {
      'ios',
      'macos',
      'windows',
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
      build.windowsMediaKitRef.allMatches(generated).length ==
          (target == 'windows' ? 7 : 0),
      '$target media-kit',
    );
  }
  final pins = forks.pins();
  final used = build.targets.expand(forks.branches).toSet();
  check(
    used.length == pins.length && used.containsAll(pins.keys),
    'Missing or unused pins',
  );
  for (final target in build.targets) {
    final names = forks
        .branches(target)
        .map((b) => pins[b]!['package'])
        .toList();
    check(
      names.join(',') ==
          [
            'flutter',
            'material_ui',
            if (target == 'ios') ...['cupertino_ui', 'device_info_plus'],
            if (target == 'web') 'cached_network_image_ce',
          ].join(','),
      '$target packages',
    );
  }
  for (final entry in pins.entries) {
    final pin = entry.value;
    for (final key in ['base', 'sha']) {
      check(RegExp(r'^[a-f0-9]{40}$').hasMatch(pin[key]), '${entry.key} $key');
    }
    if (pin['package'] == 'flutter') {
      check(
        pin['base'] == build.flutterRevision,
        'Flutter framework and engine mismatch',
      );
    }
    if (!args.contains('--sources')) continue;
    final dir = forks.checkout(pin, args.contains('--offline'));
    String source(String file) =>
        File('${dir.path}/lib/src/$file.dart').readAsStringSync();
    final branch = entry.key;
    if (branch.startsWith('framework-')) {
      check(
        source('widgets/routes').contains('gesturePop') ==
            branch.endsWith('-ios'),
        branch,
      );
      check(
        source('widgets/scrollable').contains('isDyAllowed') !=
            branch.endsWith('-common'),
        branch,
      );
    } else if (branch.startsWith('material-')) {
      check(
        source('bottom_sheet').contains(
              '..gestureSettings = MediaQuery.maybeGestureSettingsOf(context)',
            ) ==
            branch.endsWith('-android'),
        branch,
      );
      check(
        source('scaffold').contains('popGestureEnabled: true') ==
            branch.endsWith('-ios'),
        branch,
      );
    } else if (branch == 'cupertino-ios') {
      check(source('route').contains('popGestureEnabled_'), branch);
    } else if (branch == 'cache-web') {
      check(source('cache/extension').contains('BigInt'), branch);
      check(
        File(
          '${dir.parent.path}/cached_network_image_platform_interface/LICENSE',
        ).existsSync(),
        'Missing image interface license',
      );
    } else if (branch == 'device-ios') {
      check(
        File(
          '${dir.path}/ios/device_info_plus/Sources/device_info_plus/FPPDeviceInfoPlusPlugin.m',
        ).readAsStringSync().contains('__IPHONE_OS_VERSION_MAX_ALLOWED'),
        branch,
      );
    }
  }
  stdout.writeln('Build configuration checks passed.');
}
