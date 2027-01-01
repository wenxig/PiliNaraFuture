import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import 'package:pilinarafuture/features/replies/data/model_source.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';

final class FakeModelSource implements ModelSource {
  String tag = 'v2.0.0';
  Map<ModelAsset, List<int>> files = {
    .compact: [1, 2, 3],
    .names: [4, 5],
    .features: [6],
  };
  final received = <ModelAsset>[];
  ModelAsset? damage;
  bool offline = false;
  Future<void> Function(CancelToken)? wait;

  Map<String, Object> get release => {
    'tag_name': tag,
    'assets': [
      for (final entry in files.entries)
        ModelBlob(
          entry.key,
          entry.value.length,
          sha256.convert(entry.value).toString(),
        ).toJson(),
      {
        'name': 'unrelated.zip',
        'browser_download_url': 'https://example.invalid',
      },
    ],
  };

  @override
  Future<Object?> latest(CancelToken cancel) async {
    if (offline) throw DioException(requestOptions: RequestOptions());
    return release;
  }

  @override
  Future<void> transfer(
    ModelPackage package,
    ModelBlob blob,
    File part,
    CancelToken cancel,
    void Function(int received) progress,
  ) async {
    received.add(blob.asset);
    if (offline) throw DioException(requestOptions: RequestOptions());
    final bytes = files[blob.asset]!;
    await part.writeAsBytes(
      blob.asset == damage ? List.filled(bytes.length, 0) : bytes,
    );
    progress(bytes.length);
    await wait?.call(cancel);
  }
}
