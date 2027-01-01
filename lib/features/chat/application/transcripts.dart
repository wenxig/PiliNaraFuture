import 'dart:math' show min;

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show compute;

import 'package:pilinarafuture/features/subtitles/application/transcript.dart';
import 'package:pilinarafuture/observability/performance.dart';

typedef ChatClip = ({int aid, String bvid, int cid, String? subtitleUrl});
typedef PartRequest = ({int cid, int page, String title, int? duration});

final class PartTranscript {
  const PartTranscript(this.part, this.subtitleText);

  final PartRequest part;
  final String? subtitleText;
  String get title => part.title;
  int get page => part.page;
  int get charCount => subtitleText?.length ?? 0;
  bool get hasSubtitle => charCount > 0;
}

/// A missing track has useful metadata. A failed request does not, and must
/// remain available for retry. Never append a partial response from a previous
/// login or a previous conversation.
final class ChatTranscripts {
  const ChatTranscripts({
    required this._revision,
    required this._lookup,
    required this._body,
  });

  final int Function() _revision;
  final Future<String?> Function(ChatClip, int, CancelToken) _lookup;
  final Future<List<Object?>?> Function(String, CancelToken) _body;

  Future<AnalysisTranscript?> read(String url, CancelToken token) {
    final session = _revision();
    bool current() => !token.isCancelled && _revision() == session;
    return appPerformance.measure<AnalysisTranscript?>(
      Operation.subtitle,
      () async {
        if (!current()) return null;
        final cues = await _body(url, token);
        if (!current() || cues == null || cues.isEmpty) return null;
        // The worker pays an extra copy. On short clips that costs more
        // than the scan itself, especially on the initial subtitle request.
        final text = cues.length < 1000
            ? Transcript.forAnalysis(cues)
            : await compute(Transcript.forAnalysis, cues);
        return current() ? text : null;
      },
      classify: (text) => !current()
          ? .cancelled
          : text == null
          ? .failed
          : .success,
    );
  }

  Future<List<PartTranscript>> load(
    ChatClip clip,
    List<PartRequest> parts,
    CancelToken token,
  ) {
    final session = _revision();
    bool current() => !token.isCancelled && _revision() == session;
    return appPerformance.measure<List<PartTranscript>>(
      Operation.chatParts,
      () async {
        final results = List<PartTranscript?>.filled(parts.length, null);
        var cursor = 0;
        Future<void> worker() async {
          while (current() && cursor < parts.length) {
            final index = cursor++;
            final part = parts[index];
            try {
              final cached = part.cid == clip.cid ? clip.subtitleUrl : null;
              final url = cached != null && cached.isNotEmpty
                  ? cached
                  : await _lookup(clip, part.cid, token);
              if (!current()) return;
              if (url == null || url.isEmpty) {
                results[index] = PartTranscript(part, null);
                continue;
              }
              final transcript = await read(url, token);
              if (!current()) return;
              if (transcript != null) {
                results[index] = PartTranscript(part, transcript.text);
              }
            } catch (_) {
              // Keep the remaining parts usable if this part failed.
              if (!current()) return;
            }
          }
        }

        await Future.wait(List.generate(min(3, parts.length), (_) => worker()));
        return current() ? results.nonNulls.toList() : const <PartTranscript>[];
      },
      classify: (items) => !current()
          ? .cancelled
          : items.length == parts.length
          ? .success
          : items.isEmpty
          ? .failed
          : .incomplete,
    );
  }
}
