import 'package:pilinarafuture/domain/content_range.dart';

/// The expected offsets in the target file, not just this response body.
/// A server may ignore a Range request, or return less than was requested.
sealed class DownloadRange {
  const DownloadRange();

  static DownloadRange validate({
    required int offset,
    required int status,
    required String? contentRange,
    required int contentLength,
    int? previousTotal,
  }) {
    if (status == 416 &&
        offset > 0 &&
        parseUnsatisfiedLength(contentRange) == offset &&
        (previousTotal == null || previousTotal == offset)) {
      return ExistingFile(offset);
    }
    if (status == 200 && contentLength != 0 && contentRange == null) {
      final length = contentLength > 0 ? contentLength : null;
      return WriteRange(0, length, length, replace: offset > 0);
    }
    if (status == 206) {
      final range = parseContentRange(contentRange);
      if (range != null && range.start == offset) {
        final next = range.end + 1;
        final total = range.total ?? previousTotal;
        if (next > offset &&
            (total == null || next <= total) &&
            (previousTotal == null || previousTotal == total) &&
            (contentLength < 0 || contentLength == next - offset)) {
          return WriteRange(offset, next, total);
        }
      }
    }
    throw const FormatException('Inconsistent media range');
  }
}

final class ExistingFile extends DownloadRange {
  const ExistingFile(this.length);
  final int length;
}

final class WriteRange extends DownloadRange {
  const WriteRange(this.start, this.next, this.total, {this.replace = false});
  final int start;
  final int? next, total;
  final bool replace;
  bool get complete => next == total;
}
