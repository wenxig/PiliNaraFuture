import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import 'package:pilinarafuture/domain/content_range.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/http/transport/retry_after.dart';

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

typedef ModelLocation = ({Uri uri, String? accept});
const _repo = 'wenxig/anti-deepseek';
final modelCatalogUri = Uri.https(
  'api.github.com',
  '/repos/$_repo/releases/latest',
);

/// Retain just the requested host and its cooldown. No raw response,
/// request data, or response text needs to reach a widget.
final class ModelRateLimit implements Exception {
  const ModelRateLimit(this.host, this.delay);
  final String host;
  final Duration delay;

  static final _epoch = RegExp(r'^[0-9]{1,10}$');
  static ModelRateLimit? from(DioException error) {
    final status = error.response?.statusCode;
    if (status != 403 && status != 429) return null;
    final headers = error.response!.headers;
    final exhausted = headers['x-ratelimit-remaining']?.singleOrNull == '0';
    var delay = headers.retryAfter;
    if (status == 403 && !exhausted && delay == null) return null;
    if (exhausted) {
      final reset = headers['x-ratelimit-reset']?.singleOrNull;
      if (reset != null && _epoch.hasMatch(reset)) {
        final until = DateTime.fromMillisecondsSinceEpoch(
          int.parse(reset) * 1000,
        );
        final remaining = until.difference(headers.responseTime);
        if (delay == null || remaining > delay) delay = remaining;
      }
    }
    return ModelRateLimit(
      error.requestOptions.uri.host,
      delay != null && delay > Duration.zero
          ? delay
          : const Duration(minutes: 1),
    );
  }
}

/// Ignore URLs from release metadata. Only the exact embedded v1.3.0
/// classifier can be fetched from a source commit. GitHub's Contents API
/// serves the same bytes on networks where its raw domain is unavailable.
List<ModelLocation> modelLocations(ModelPackage package, ModelBlob blob) {
  if (blob.isLegacyClassifier) {
    const commit = 'f91a463a9d8325f9560ae48da23bfb87a872b398';
    const path = 'inference/image/classifier.npz';
    return [
      (
        uri: Uri.https('api.github.com', '/repos/$_repo/contents/$path', {
          'ref': commit,
        }),
        accept: 'application/vnd.github.raw+json',
      ),
      (
        uri: Uri.https('raw.githubusercontent.com', '/$_repo/$commit/$path'),
        accept: null,
      ),
    ];
  }
  return [
    (
      uri: Uri.https(
        'github.com',
        '/$_repo/releases/download/${package.tag}/${blob.asset.filename}',
      ),
      accept: null,
    ),
  ];
}

/// Only retry a connection or response failure before any bytes enter the
/// destination. Never retry a cancellation, a rate limit or an invalid payload.
Future<Response<ResponseBody>> requestModelBody(
  List<ModelLocation> locations,
  CancelToken cancel,
  Future<Response<ResponseBody>> Function(ModelLocation) fetch,
) async {
  for (final (index, location) in locations.indexed) {
    if (cancel.isCancelled) throw cancel.cancelError!;
    try {
      final result = await fetch(location);
      if (result.realUri.scheme != 'https') {
        throw const FormatException('Invalid model response');
      }
      return result;
    } on DioException catch (error) {
      if (cancel.isCancelled || CancelToken.isCancel(error)) rethrow;
      if (ModelRateLimit.from(error) case final limit?) throw limit;
      if (index + 1 == locations.length) rethrow;
    }
  }
  throw const FormatException('Missing model source');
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
    } on DioException catch (error) {
      if (ModelRateLimit.from(error) case final limit?) throw limit;
      rethrow;
    } finally {
      dio.close(force: true);
    }
  }

  @override
  Future<Object?> latest(CancelToken cancel) => _using((dio) async {
    final result = await dio.getUri<Object?>(
      modelCatalogUri,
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
  ) => _using(
    (dio) => transferModelBytes(
      part: part,
      size: blob.size,
      cancel: cancel,
      progress: progress,
      fetch: (offset) => requestModelBody(
        modelLocations(package, blob),
        cancel,
        (location) => dio.getUri<ResponseBody>(
          location.uri,
          cancelToken: cancel,
          options: Options(
            responseType: ResponseType.stream,
            headers: {
              HttpHeaders.acceptHeader: ?location.accept,
              HttpHeaders.acceptEncodingHeader: 'identity',
              if (offset > 0) HttpHeaders.rangeHeader: 'bytes=$offset-',
            },
          ),
        ),
      ),
    ),
  );
}

/// The caller verifies the complete SHA-256 before publication. Only append
/// the exact suffix of the same size representation. A standard full-body
/// response means the host ignored Range, so safely restart at byte zero.
Future<void> transferModelBytes({
  required File part,
  required int size,
  required CancelToken cancel,
  required void Function(int received) progress,
  required Future<Response<ResponseBody>> Function(int offset) fetch,
}) async {
  var bytes = await ModelStore.bytesOnDisk(part, size);
  if (bytes > 0) progress(bytes);
  if (cancel.isCancelled) throw cancel.cancelError!;
  if (bytes == size) return;
  final response = await fetch(bytes);
  final body = response.data;
  if (cancel.isCancelled) throw cancel.cancelError!;
  if (body == null) throw const FormatException('Empty model response');
  final ranges = response.headers[HttpHeaders.contentRangeHeader];
  if (response.statusCode == HttpStatus.partialContent) {
    final range = parseContentRange(ranges?.singleOrNull);
    if (range == null ||
        range.start != bytes ||
        range.end != size - 1 ||
        range.total != size) {
      throw const FormatException('Invalid model byte range');
    }
  } else if (response.statusCode == HttpStatus.ok && ranges == null) {
    if (bytes != 0) progress(0);
    bytes = 0;
  } else {
    throw const FormatException('Unexpected model response');
  }
  if (cancel.isCancelled) throw cancel.cancelError!;
  final sink = await part.open(
    mode: bytes == 0 ? FileMode.write : FileMode.append,
  );
  try {
    await for (final block in body.stream) {
      if (cancel.isCancelled) throw cancel.cancelError!;
      bytes += block.length;
      if (bytes > size) throw const FormatException('Unexpected model size');
      await sink.writeFrom(block);
      progress(bytes);
    }
    if (cancel.isCancelled) throw cancel.cancelError!;
    if (bytes != size) throw const HttpException('Incomplete model');
  } finally {
    await sink.close();
  }
}
