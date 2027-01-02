import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:anti_deepseek/anti_deepseek.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';

import '../../tool/performance/model_verification.dart'
    show measureVerification;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory root;
  late File file;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('review-file-');
    file = File.fromUri(root.uri.resolve('模型 path.part'));
  });
  tearDown(() => root.delete(recursive: true));

  test('verification reads the exact file across block boundaries', () async {
    for (final n in [1, 65535, 65536, 65537, 196627]) {
      final bytes = Uint8List.fromList(List.generate(n, (i) => i % 251));
      final digest = sha256.convert(bytes).toString();
      await file.writeAsBytes(bytes);
      expect(await verifyReviewFile(file.path, n, digest), isTrue);
      expect(await verifyReviewFile(file.path, n + 1, digest), isFalse);
      expect(await verifyReviewFile(file.path, n - 1, digest), isFalse);
      bytes.last ^= 1;
      await file.writeAsBytes(bytes);
      expect(await verifyReviewFile(file.path, n, digest), isFalse);
    }
  });

  test(
    'the store rejects incomplete or corrupted files, without loading a graph',
    () async {
      final payload = Uint8List(65543)..first = 8;
      final blob = ModelBlob(
        .linearLow,
        payload.length,
        sha256.convert(payload).toString(),
      );
      Future<bool> check() => ModelStore.verify(file, blob);
      expect(await check(), isFalse);
      await file.writeAsBytes(payload);
      expect(await check(), isTrue);
      await file.writeAsBytes(payload.sublist(1));
      expect(await check(), isFalse);
      await file.writeAsBytes([...payload, 0]);
      expect(await check(), isFalse);
      payload.last = 1;
      await file.writeAsBytes(payload);
      expect(await check(), isFalse);
      await file.delete();
      expect(await check(), isFalse);
    },
  );

  test('absent or malformed input cannot match a legitimate prefix', () async {
    final bytes = utf8.encode('文件');
    final digest = sha256.convert(bytes).toString();
    Future<bool> matches(String path, String hash) =>
        verifyReviewFile(path, bytes.length, hash);
    expect(await matches(file.path, digest), isFalse);
    await file.writeAsBytes(bytes);
    expect(await matches('${file.path}\x00other', digest), isFalse);
    expect(await matches(file.path, '${digest.substring(1)}\x00'), isFalse);
    expect(await matches(file.path, digest.substring(1)), isFalse);
    expect(await matches(file.path, 'g' * 64), isFalse);
    await file.writeAsBytes([]);
    expect(
      await verifyReviewFile(file.path, 0, sha256.convert([]).toString()),
      isFalse,
    );
  });

  test(
    'paired verification uses a balanced order and exports durations only',
    () async {
      final data = utf8.encode('sample data, not a model');
      await file.writeAsBytes(data);
      final blob = ModelBlob(
        .linearLow,
        data.length,
        sha256.convert(data).toString(),
      );
      final result = await measureVerification(file, blob, passes: 2);
      expect(result['order'], 'ABBA');
      for (final key in ['dartUs', 'rustUs']) {
        expect(result[key], hasLength(2));
        expect(result[key], everyElement(greaterThan(0)));
      }
      final encoded = jsonEncode(result);
      for (final label in [file.path, '模型', 'sample', blob.sha256]) {
        expect(encoded, isNot(contains(label)));
      }
      await expectLater(
        measureVerification(file, blob, passes: 3),
        throwsArgumentError,
      );
      await file.delete();
      await expectLater(
        measureVerification(file, blob, passes: 2),
        throwsStateError,
      );
    },
  );

  if (Platform.environment['PILI_MODEL_TEST_DIR'] case final input?) {
    test(
      'each local v1.3.0 graph and companion passes the native verifier',
      () async {
        final source = Directory(input);
        for (final package in bundledCatalog.values) {
          for (final blob in package.files) {
            final path = File.fromUri(source.uri.resolve(blob.asset.filename))
                .path;
            expect(
              await ModelStore.verify(File(path), blob),
              isTrue,
              reason: blob.asset.name,
            );
          }
        }
      },
    );
  }
}
