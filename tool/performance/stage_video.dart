// Only prepare an isolated generated profile. Never package user files in the
// normal app or copy unlisted content from the input directory.
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;

import 'video_corpus.dart';

Future<void> stageVideo(Directory project, Directory source) async {
  final assets = Directory('${project.path}/assets');
  final spec = File('${project.path}/pubspec.yaml');
  final target = Directory('${project.path}/$corpusAssets');
  FileSystemEntityType kind(String name) =>
      FileSystemEntity.typeSync(name, followLinks: false);
  if (kind(project.path) != FileSystemEntityType.directory ||
      kind('${project.path}/.generated') != FileSystemEntityType.file ||
      kind(assets.path) != FileSystemEntityType.directory ||
      kind(spec.path) != FileSystemEntityType.file ||
      kind(path.normalize(target.path)) != FileSystemEntityType.notFound) {
    throw StateError('Run tool/build.dart <target> --prepare first');
  }
  final before = spec.readAsStringSync();
  const marker = '\n  assets:\n';
  if (marker.allMatches(before).length != 1 || before.contains(corpusAssets)) {
    throw StateError('Unexpected generated asset configuration');
  }
  final inputs = videoInputs(source);
  target.createSync();
  for (final input in inputs) {
    final name = path.basename(input.path);
    final copy = input.copySync(path.join(target.path, name));
    final digest = await sha256.bind(copy.openRead()).first;
    stdout.writeln('$digest  $name');
  }
  spec.writeAsStringSync(
    before.replaceFirst(marker, '$marker    - $corpusAssets\n'),
  );
}

Future<void> main(List<String> args) async {
  if (args.length != 2 || !const {'android', 'ios'}.contains(args.first)) {
    throw ArgumentError('Expected android|ios and a video input directory');
  }
  await stageVideo(
    Directory('.dart_tool/pili/${args.first}'),
    Directory(args[1]),
  );
}
