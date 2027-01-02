import 'package:dio/dio.dart';

import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/playback/session.dart';
import 'package:pilinarafuture/playback/tracks.dart';

typedef ReadClipIntro = Future<VideoDetailData?> Function(
  ShortsVideo,
  CancelToken,
);
typedef ReadClipTracks = Future<MediaTracks?> Function(
  ShortsVideo,
  int,
  CancelToken,
);
typedef ClipMedia = ({int cid, Duration duration, MediaTracks tracks});

enum ClipStage { details, stream, playing, failed }

enum ClipRejection { missingPart, missingStream }

/// Network reads can be replaced immediately. Native opens are serialized,
/// and an output becomes visible only if the originating activation still owns it.
final class ClipPlayback<T extends Object> {
  ClipPlayback({
    required this.video,
    required this.intro,
    required this.tv,
    required this.dash,
    required this.open,
    required this.release,
    required this.onStage,
    required this.onDetail,
    required this.onReject,
  });
  final ShortsVideo video;
  final ReadClipIntro intro;
  final ReadClipTracks tv, dash;
  final Future<T?> Function(ClipMedia media, SourceLoad load) open;
  final Future<void> Function(T output) release;
  final void Function(ClipStage) onStage;
  final void Function(VideoDetailData?) onDetail;
  final void Function(ClipRejection) onReject;
  final _session = PlaybackSession(observe: appPerformance.begin);
  final _reads = RequestSlot();
  T? _output;
  T? get output => _output;
  bool _closed = false;
  Future<void>? _closing;
  Future<void> activate() {
    if (_closed || _output != null) return Future.value();
    return _reads.run(_load);
  }

  Future<void> _release(T output) async {
    try {
      await release(output);
    } catch (_) {
      // A platform teardown error cannot reattach a discarded decoder.
    }
  }

  void pause() {
    _reads.invalidate();
    _session.handoff();
    final previous = _output;
    _output = null;
    if (previous != null) _closing = _release(previous);
  }

  void dispose() {
    if (_closed) return;
    _closed = true;
    pause();
    _session.close();
    _reads.close();
  }

  Future<void> _load(ReadAttempt request) async {
    try {
      onStage(.details);
      final detail = await intro(video, request.token);
      if (!request.current) return;
      onDetail(detail);
      if (!request.current) return;
      final cid = detail?.cid ?? video.cid;
      if (cid == null) {
        onReject(.missingPart);
        return;
      }
      final duration = Duration(seconds: detail?.duration ?? video.duration);
      onStage(.stream);
      final tracks = await appPerformance.measure(
        Operation.playUrl,
        () async {
          final preferred = await tv(video, cid, request.token);
          if (preferred != null || !request.current) return preferred;
          return dash(video, cid, request.token);
        },
        classify: (value) => !request.current
            ? Outcome.cancelled
            : value == null
            ? Outcome.failed
            : Outcome.success,
      );
      if (!request.current) return;
      if (tracks == null) {
        onReject(.missingStream);
        return;
      }
      final media = (cid: cid, duration: duration, tracks: tracks);
      final opened = await _session.open(
        autoplay: true,
        prepare: (load) async {
          if (_closing case final closing?) await closing;
          _closing = null;
          if (!load.current) return;
          final output = await open(media, load);
          if (!load.current) {
            if (output != null) await _release(output);
            return;
          }
          if (output == null) throw StateError('Missing clip output');
          _output = output;
        },
      );
      if (request.current && opened != null) onStage(.playing);
    } catch (_) {
      if (request.current) onStage(.failed);
    }
  }
}
