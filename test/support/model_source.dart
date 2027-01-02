import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';

import 'package:pilinarafuture/features/replies/data/model_source.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';

final class FakeModelSource implements ModelSource {
  String tag = 'v2.0.1';
  Map<ModelAsset, List<int>> files = {
    .neuralLite: [1, 2, 3],
    .image: [4, 5],
    .linearLow: [6],
  };
  final received = <ModelAsset>[];
  ModelAsset? damage;
  bool offline = false;
  ModelRateLimit? catalogLimit;
  ModelRateLimit? transferLimit;
  int checks = 0;
  int? limit;
  final offsets = <int>[];
  Future<void> Function(CancelToken)? wait;

  Map<String, Object> get release => {
    'tag_name': tag,
    'assets': [
      for (final entry in files.entries)
        ModelBlob(
          entry.key,
          entry.value.length,
          sha256.convert(entry.value).toString(),
        ).toJson(tag),
      {
        'name': 'unrelated.zip',
        'browser_download_url': 'https://example.invalid',
      },
    ],
  };

  @override
  Future<Object?> latest(CancelToken cancel) async {
    checks++;
    if (catalogLimit case final limit?) throw limit;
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
    if (transferLimit case final limit?) throw limit;
    if (offline) throw DioException(requestOptions: RequestOptions());
    final bytes = files[blob.asset]!;
    await transferModelBytes(
      part: part,
      size: blob.size,
      cancel: cancel,
      progress: progress,
      fetch: (offset) async {
        offsets.add(offset);
        final data = blob.asset == damage
            ? List<int>.filled(bytes.length, 0)
            : bytes;
        final status = offset == 0 ? 200 : 206;
        return Response<ResponseBody>(
          data: ResponseBody.fromBytes(data.sublist(offset, limit), status),
          requestOptions: RequestOptions(),
          statusCode: status,
          headers: Headers.fromMap({
            if (offset > 0)
              HttpHeaders.contentRangeHeader: [
                'bytes $offset-${bytes.length - 1}/${bytes.length}',
              ],
          }),
        );
      },
    );
    await wait?.call(cancel);
  }
}
