import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
// protoc_plugin only exposes the descriptor and plugin messages under src.
// ignore: implementation_imports
import 'package:protoc_plugin/src/gen/google/protobuf/compiler/plugin.pb.dart';
// ignore: implementation_imports
import 'package:protoc_plugin/src/gen/google/protobuf/descriptor.pb.dart';

Future<void> main(List<String> args) async {
  final root = Platform.script.resolve('../../');
  if (args.contains('--json')) {
    final schema = FileDescriptorSet.fromBuffer(
      File.fromUri(root.resolve(_descriptor)).readAsBytesSync(),
    );
    stdout.writeln(
      const JsonEncoder.withIndent('  ').convert(schema.toProto3Json()),
    );
    return;
  }
  await generate(root);
}

const _descriptor = 'tool/grpc/bilibili.pb';

Future<List<Uri>> generate(Uri root) async {
  final descriptor = root.resolve(_descriptor);
  final data = File.fromUri(descriptor).readAsBytesSync();
  final schema = FileDescriptorSet.fromBuffer(data);
  final protos = schema.file
      .map((f) => f.name)
      .where((name) => name.startsWith('bilibili/'));
  final outputs = <String, File>{};
  for (final name in protos) {
    if (!RegExp(r'^bilibili/[a-z0-9_/]+\.proto$').hasMatch(name)) {
      throw FormatException('Invalid protocol path', name);
    }
    for (final suffix in ['pb', 'pbenum', 'pbjson']) {
      final path = name.replaceFirst('.proto', '.$suffix.dart');
      outputs[path] = File.fromUri(root.resolve('lib/grpc/$path'));
    }
  }

  // Check all files, including partial checkouts and stale outputs from other branches.
  final inputs = [
    descriptor,
    root.resolve('pubspec.lock'),
    root.resolve('tool/grpc/generate.dart'),
    root.resolve('tool/grpc/compile.dart'),
  ];
  final files = [...inputs.map(File.fromUri), ...outputs.values];
  final stamp = File.fromUri(root.resolve('.dart_tool/grpc.sha256'));
  String fingerprint() =>
      files.map((f) => sha256.convert(f.readAsBytesSync())).join('\n');
  if (!stamp.existsSync() ||
      !files.every((f) => f.existsSync()) ||
      stamp.readAsStringSync() != fingerprint()) {
    final request = CodeGeneratorRequest(
      protoFile: schema.file,
      fileToGenerate: protos,
    );
    final compiler = await Process.start(
      Platform.resolvedExecutable,
      ['--packages=.dart_tool/package_config.json', 'tool/grpc/compile.dart'],
      workingDirectory: root.toFilePath(),
    );
    final errors = compiler.stderr.transform(utf8.decoder).join();
    final bytes = compiler.stdout.fold(
      BytesBuilder(),
      (b, data) => b..add(data),
    );
    compiler.stdin.add(request.writeToBuffer());
    await compiler.stdin.close();
    final result = await compiler.exitCode;
    if (result != 0) {
      throw StateError('protoc_plugin exited with $result: ${await errors}');
    }
    final response = CodeGeneratorResponse.fromBuffer(
      (await bytes).takeBytes(),
    );
    if (response.hasError()) throw StateError(response.error);
    final generated = {
      for (final file in response.file) file.name: file.content,
    };
    if (outputs.isEmpty ||
        generated.length != outputs.length ||
        !outputs.keys.every(generated.containsKey)) {
      throw StateError('Unexpected protoc_plugin output');
    }
    for (final MapEntry(key: path, value: file) in outputs.entries) {
      final content = generated[path]!;
      if (file.existsSync() && file.readAsStringSync() == content) continue;
      file
        ..createSync(recursive: true)
        ..writeAsStringSync(content);
    }
    stamp
      ..createSync(recursive: true)
      ..writeAsStringSync(fingerprint());
  }
  // The hook runner treats dependencies written during a build as stale inputs.
  return inputs;
}
