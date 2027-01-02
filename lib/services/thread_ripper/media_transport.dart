/// The boundary between the scheduler and the network: one ranged GET against
/// one candidate URL. This is the Dart stand-in for the userscript's
/// `fetch(candidate.href, { headers: { Range } })`.
library;

import 'dart:async';

import 'package:pilinarafuture/services/thread_ripper/outcome.dart'
    show AbortReason;

/// One ranged GET the scheduler asks a transport to perform.
class MediaFetchRequest {
  const MediaFetchRequest({
    required this.url,
    required this.start,
    required this.end,
  });

  /// The candidate URL to fetch.
  final String url;

  /// Inclusive first byte of the wanted range.
  final int start;

  /// Inclusive last byte of the wanted range.
  final int end;
}

/// Response headers and body of one ranged GET. The body is a single-subscription
/// stream: it ends at EOF and errors on read failures, exactly like the chunks
/// of a `fetch()` body reader.
class MediaUpstreamResponse {
  const MediaUpstreamResponse({
    required this.statusCode,
    required this.finalUrl,
    required this.redirected,
    required this.headers,
    required this.body,
  });

  final int statusCode;

  /// The URL the response finally landed on (after redirects).
  final String finalUrl;

  /// Whether at least one redirect was followed to get here.
  final bool redirected;

  /// Response headers, field names lower-cased.
  final Map<String, List<String>> headers;

  /// The response body bytes.
  final Stream<List<int>> body;
}

/// Scheduler-side abort handle: the port of the upstream AbortController.
/// The scheduler aborts with a reason (`Canceled` for a lost race, `Stall`
/// for silence); the transport wires its own cancellation to [attach].
class MediaAbortHandle {
  AbortReason? abortReason;
  void Function()? _onAbort;

  /// Registers the transport's cancellation callback. Called immediately when
  /// the handle was already aborted.
  void attach(void Function() onAbort) {
    _onAbort = onAbort;
    if (abortReason != null) {
      onAbort();
    }
  }

  void abort(AbortReason reason) {
    if (abortReason != null) {
      return;
    }
    abortReason = reason;
    _onAbort?.call();
  }
}

/// Issues ranged GETs. One instance serves a whole session; `open` may be
/// called any number of times concurrently. Implementations must honor
/// [MediaAbortHandle]: once aborted, `open` fails or the body stream errors,
/// and the failure carries [MediaAbortHandle.abortReason] back to the
/// scheduler.
abstract class MediaTransport {
  Future<MediaUpstreamResponse> open(
    MediaFetchRequest request,
    MediaAbortHandle abort,
  );
}
