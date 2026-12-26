import 'dart:io' show File;

import 'package:dio/dio.dart';
import 'package:file/memory.dart';
import 'package:flutter/painting.dart';
import 'package:pilinarafuture/http/bili_client.dart';

abstract final class CacheManager {
  static final manager = _BrowserCache();
  static Future<void> ensureInitialized() async {}
  static Future<int> loadApplicationCache() async =>
      PaintingBinding.instance.imageCache.currentSizeBytes;
  static Future<void> clearLibraryCache({bool reportErrors = false}) async =>
      PaintingBinding.instance.imageCache.clear();
}

/// HTTP caching belongs to the browser. Callers that need a File (e.g. SVG
/// decoding) receive an in-memory copy scoped to that download.
class _BrowserCache {
  final _client = createResourceClient();
  Future<({File file})?> getFileFromCache(String url) async => null;
  Future<File> getSingleFile(
    String url, {
    String? key,
    Map<String, String>? headers,
  }) async {
    final response = await _client.get<List<int>>(
      url,
      options: Options(headers: headers, responseType: ResponseType.bytes),
    );
    return MemoryFileSystem().file('image')..writeAsBytesSync(response.data!);
  }
}
