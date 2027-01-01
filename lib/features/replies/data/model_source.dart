import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';

abstract interface class ModelSource {
  Future<Object?> latest(CancelToken cancel);
  Future<void> transfer(
    ModelPackage package,
    ModelBlob blob,
    File part,
    CancelToken cancel,
    void Function(int received) progress,
  );
}

/// Model requests must never inherit app cookies, headers or a login handler.
final class GitHubModelSource implements ModelSource {
  const GitHubModelSource();

  static Future<T> _using<T>(Future<T> Function(Dio) request) async {
    // Keep the app's resource proxy, but model downloads and their release
    // manifests always require the platform's standard TLS verification.
    final dio =
        Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 60),
              headers: {'User-Agent': 'PiliNaraFuture'},
            ),
          )
          ..httpClientAdapter = IOHttpClientAdapter(
            createHttpClient: () => HttpClient()..badCertificateCallback = null,
          );
    try {
      return await request(dio);
    } finally {
      dio.close(force: true);
    }
  }

  @override
  Future<Object?> latest(CancelToken cancel) => _using((dio) async {
    final result = await dio.get<Object?>(
      'https://api.github.com/repos/wenxig/anti-deepseek/releases/latest',
      cancelToken: cancel,
    );
    if (result.realUri.scheme != 'https') {
      throw const FormatException('Invalid model catalog response');
    }
    return result.data;
  });

  @override
  Future<void> transfer(
    ModelPackage package,
    ModelBlob blob,
    File part,
    CancelToken cancel,
    void Function(int received) progress,
  ) => _using((dio) async {
    final response = await dio.getUri<ResponseBody>(
      package.uri(blob),
      cancelToken: cancel,
      options: Options(responseType: ResponseType.stream),
    );
    final body = response.data;
    if (body == null || response.realUri.scheme != 'https') {
      throw const FormatException('Invalid model response');
    }
    var bytes = 0;
    final sink = part.openWrite();
    try {
      await sink.addStream(
        body.stream.map((block) {
          if (cancel.isCancelled) throw cancel.cancelError!;
          bytes += block.length;
          if (bytes > blob.size) {
            throw const FormatException('Unexpected model size');
          }
          progress(bytes);
          return block;
        }),
      );
      if (bytes != blob.size) throw const FormatException('Incomplete model');
    } finally {
      await sink.close();
    }
  });
}
