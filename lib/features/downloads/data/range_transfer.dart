import 'dart:io';

import 'package:dio/dio.dart';
import 'package:pilinarafuture/features/downloads/domain/download_range.dart';

/// Never open a target for append until its range has been verified. In
/// particular a full reply to a resume attempt must replace the old prefix
/// only after the new stream has been entirely written and closed.
final class RangeTransfer {
  RangeTransfer({
    required this.target,
    required this.read,
    required this.cancellation,
    this.onProgress,
  });

  final File target;
  final Future<ResponseBody> Function(int offset, CancelToken token) read;
  final CancelToken cancellation;
  final void Function(int, int)? onProgress;
  final _elapsed = Stopwatch();
  int? _lastSecond;

  void _checkActive() {
    if (cancellation.cancelError case final error?) throw error;
  }

  Future<void> run() async {
    _elapsed.start();
    await target.parent.create(recursive: true);
    int offset;
    try {
      offset = await target.length();
    } on PathNotFoundException {
      offset = 0;
    }
    int? total;
    while (true) {
      _checkActive();
      final body = await read(offset, cancellation);
      var consumed = false;
      Directory? temporary;
      try {
        _checkActive();
        final headers = Headers.fromMap(body.headers);
        final length = headers.value(HttpHeaders.contentLengthHeader);
        final encoding = headers.value(HttpHeaders.contentEncodingHeader);
        if (body.statusCode != 416 &&
            encoding != null &&
            encoding.toLowerCase() != 'identity') {
          throw const FormatException('Unexpected media encoding');
        }
        if (length != null && !RegExp(r'^[0-9]+$').hasMatch(length)) {
          throw const FormatException('Invalid content length');
        }
        final range = DownloadRange.validate(
          offset: offset,
          status: body.statusCode,
          contentRange: headers.value(HttpHeaders.contentRangeHeader),
          contentLength: length == null ? -1 : int.parse(length),
          previousTotal: total,
        );
        if (range case ExistingFile(:final length)) {
          onProgress?.call(length, length);
          return;
        }
        final part = range as WriteRange;
        if (part.replace) {
          temporary = await target.parent.createTemp('.replacement-');
        }
        final file = temporary == null
            ? target
            : File('${temporary.path}/part');
        _checkActive();
        final sink = file.openWrite(
          mode: part.start == 0 ? FileMode.writeOnly : FileMode.writeOnlyAppend,
        );
        consumed = true;
        final written = await _write(sink, part, body);
        _checkActive();
        if (temporary != null) await file.rename(target.path);
        if (part.complete) {
          onProgress?.call(written, written);
          return;
        }
        offset = written;
        total = part.total;
      } finally {
        if (!consumed) await body.stream.listen(null).cancel();
        if (temporary != null) await temporary.delete(recursive: true);
      }
    }
  }

  Future<int> _write(IOSink sink, WriteRange part, ResponseBody body) async {
    var received = part.start;
    final expected = part.next;
    await body.stream
        .map<List<int>>((bytes) {
          _checkActive();
          received += bytes.length;
          if (expected != null && received > expected) {
            throw const FormatException('Excess media data');
          }
          final second = _elapsed.elapsed.inSeconds;
          if (second != _lastSecond) {
            _lastSecond = second;
            onProgress?.call(received, part.total ?? 0);
          }
          return bytes;
        })
        .pipe(sink);
    if (received == part.start || expected != null && received != expected) {
      throw const FormatException('Incomplete media data');
    }
    return received;
  }
}
