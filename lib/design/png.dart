import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pilinarafuture/observability/performance.dart';

/// A preview keeps ownership while visible. One-shot callers may transfer
/// the frame here so it is released even when native encoding fails.
Future<Uint8List?> encodePng(ui.Image? image, {bool dispose = false}) async {
  if (image == null) return null;
  try {
    return await appPerformance.measure(
      Operation.imageEncode,
      () async {
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        return bytes?.buffer.asUint8List(
          bytes.offsetInBytes,
          bytes.lengthInBytes,
        );
      },
      classify: (data) => data == null ? .failed : .success,
    );
  } finally {
    if (dispose) image.dispose();
  }
}
