import 'dart:io' show ProcessInfo;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/painting.dart';
import 'package:pilinarafuture/observability/report.dart';

/// RSS is a process-wide observation. It is not the Dart heap or a measure of
/// retained objects. If the platform cannot supply it, omit the measurement.
ResourceSample readResources(int atUs, Scene scene) {
  final cache = PaintingBinding.instance.imageCache;
  int? rss;
  if (!kIsWeb) {
    try {
      final bytes = ProcessInfo.currentRss;
      if (bytes > 0) rss = bytes;
    } catch (_) {
      // Some runtimes hide process information.
    }
  }
  return ResourceSample(
    atUs: atUs,
    scene: scene,
    residentBytes: rss,
    imageBytes: cache.currentSizeBytes,
    pendingImages: cache.pendingImageCount,
    liveImages: cache.liveImageCount,
  );
}
