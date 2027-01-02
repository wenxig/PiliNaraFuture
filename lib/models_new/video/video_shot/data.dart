import 'package:collection/collection.dart';

import 'package:pilinarafuture/utils/extension/string_ext.dart';

typedef PreviewTile = ({
  String url,
  int column,
  int row,
  int columns,
  int rows,
  double aspectRatio,
});

/// A storyboard and its time index. Keeping the positions sorted preserves
/// the count of timestamps <= the cursor, even for an unordered response.
final class VideoShotData {
  VideoShotData.fromJson(Map<String, dynamic> json)
    : pvdata = json['pvdata'] as String?,
      imgXLen = json['img_x_len'] as int,
      imgYLen = json['img_y_len'] as int,
      imgXSize = (json['img_x_size'] as num?)?.toDouble() ?? 0,
      imgYSize = (json['img_y_size'] as num?)?.toDouble() ?? 0,
      image = List<String>.unmodifiable(
        (json['image'] as List).cast<String>().map((url) => url.http2https),
      ),
      index = List<int>.unmodifiable(
        List<int>.from(json['index'] as List)..sort(),
      ) {
    if (imgXLen < 1 || imgYLen < 1 || image.isEmpty || index.isEmpty) {
      throw const FormatException('Incomplete preview grid');
    }
  }

  final String? pvdata;
  final int imgXLen, imgYLen;
  final double imgXSize, imgYSize;
  final List<String> image;
  final List<int> index;

  PreviewTile at(int seconds) {
    final count = seconds >= index.last
        ? index.length
        : lowerBound(index, seconds + 1);
    // The first two timestamps bracket the first preview.
    final capacity = imgXLen * imgYLen;
    final ordinal = (count - 2).clamp(0, capacity * image.length - 1);
    final cell = ordinal % capacity;
    final ratio = imgXSize / imgYSize;
    return (
      url: image[ordinal ~/ capacity],
      column: cell % imgXLen,
      row: cell ~/ imgXLen,
      columns: imgXLen,
      rows: imgYLen,
      aspectRatio: ratio.isFinite && ratio > 0 ? ratio : 16 / 9,
    );
  }
}
