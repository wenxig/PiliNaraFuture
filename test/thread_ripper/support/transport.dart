import 'dart:async';

import 'package:pilinarafuture/services/thread_ripper/classify.dart';
import 'package:pilinarafuture/services/thread_ripper/media_transport.dart';

/// An in-memory [MediaTransport] for tests. Every request is recorded as a
/// [MockMediaRequest] that the test drives by hand.
class MockMediaTransport implements MediaTransport {
  final List<MockMediaRequest> requests = [];

  int get openCalls => requests.length;

  Iterable<MockMediaRequest> requestsFrom(String host) =>
      requests.where((r) => Uri.parse(r.request.url).host == host);

  @override
  Future<MediaUpstreamResponse> open(
    MediaFetchRequest request,
    MediaAbortHandle abort,
  ) {
    final r = MockMediaRequest._(request, abort);
    requests.add(r);
    return r._headers.future;
  }
}

/// One request a test gets to script: complete the headers, then push body
/// chunks, close, or fail — at either stage.
class MockMediaRequest {
  MockMediaRequest._(this.request, this.abort) {
    // Real transports release their response asynchronously. Keep that
    // acknowledgement in the same zone as the timeline driving the producer.
    _body = StreamController<List<int>>(
      onCancel: () => Future<void>.microtask(() => released = true),
    );
    abort.attach(_onAbort);
  }

  final MediaFetchRequest request;
  final MediaAbortHandle abort;
  final Completer<MediaUpstreamResponse> _headers =
      Completer<MediaUpstreamResponse>();
  late final StreamController<List<int>> _body;

  bool released = false;

  bool get headersResponded => _headers.isCompleted;
  bool get bodyClosed => _body.isClosed;

  void _onAbort() {
    if (!_headers.isCompleted) {
      _headers.completeError(MediaAbortedError());
    }
    if (_body.hasListener && !_body.isClosed) {
      _body.addError(MediaAbortedError());
    }
  }

  /// Completes `open` with response headers. [extraHeaders] are merged into
  /// the default (content-range when given).
  void respond({
    int status = 206,
    String? contentRange,
    String? contentType,
    Map<String, String> extraHeaders = const {},
  }) {
    _headers.complete(
      MediaUpstreamResponse(
        statusCode: status,
        finalUrl: request.url,
        redirected: false,
        headers: {
          if (contentType != null) 'content-type': [contentType],
          if (contentRange != null) 'content-range': [contentRange],
          ...extraHeaders.map((k, v) => MapEntry(k.toLowerCase(), [v])),
        },
        body: _body.stream,
      ),
    );
  }

  /// Pushes one body chunk.
  void emit(List<int> bytes) => _body.add(bytes);

  /// Ends the body normally (EOF).
  void close() => _body.close();

  /// Fails the body read (after headers): a reset/truncated connection.
  void failBody(Object error) => _body.addError(error);

  /// Fails before any response header: a connection failure.
  void failHeaders([Object? error]) {
    _headers.completeError(error ?? Exception('connect failed'));
  }
}
