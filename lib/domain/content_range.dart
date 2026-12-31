/// Parsed `Content-Range: bytes start-end/total` of an upstream response.
final class ContentRange {
  const ContentRange({
    required this.start,
    required this.end,
    this.total,
  });

  final int start;
  final int end;

  /// Total file size, null when the host sent `*`.
  final int? total;
}

final RegExp _contentRangeRegex = RegExp(
  r'^bytes (\d+)-(\d+)/(\d+|\*)$',
  caseSensitive: false,
);

/// 解析上游响应的 `Content-Range` 头；total 为 `*` 时 [ContentRange.total]
/// 为 null。形态非法、end < start 或 total <= end（同上游 classify 语义）
/// 返回 null。
ContentRange? parseContentRange(String? value) {
  if (value == null) return null;
  final match = _contentRangeRegex.firstMatch(value.trim());
  if (match == null) return null;
  final start = int.tryParse(match.group(1)!);
  final end = int.tryParse(match.group(2)!);
  if (start == null || end == null || end < start) return null;
  final totalStr = match.group(3)!;
  if (totalStr == '*') {
    return ContentRange(start: start, end: end);
  }
  final total = int.tryParse(totalStr);
  if (total == null || total <= end) return null;
  return ContentRange(start: start, end: end, total: total);
}

final _completeLength = RegExp(r'^bytes \*/(\d+)$', caseSensitive: false);

/// A 416 reply describes the selected representation's entire length.
int? parseUnsatisfiedLength(String? value) {
  if (value == null) return null;
  final digits = _completeLength.firstMatch(value.trim())?.group(1);
  return digits == null ? null : int.tryParse(digits);
}
