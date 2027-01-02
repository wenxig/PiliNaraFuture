import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/playback/resume.dart';

/// All fields belong to the same selection. In particular an outgoing UGC
/// video cannot inherit a replacement show's season ID, even when reusing
/// the same decoder.
final class ProgressVideo {
  const ProgressVideo({
    required this.cid,
    this.aid,
    this.bvid,
    this.episode,
    this.season,
    this.subtype,
    this.type = VideoType.ugc,
  });
  final int cid;
  final int? aid, episode, season, subtype;
  final String? bvid;
  final VideoType type;

  bool get reportable =>
      cid > 0 &&
      (type == VideoType.pugv ? (aid ?? 0) > 0 : bvid?.isNotEmpty == true);
}

enum ProgressEvent { position, status, finished }

typedef ReportProgress = Future<void> Function(ProgressVideo, int);

/// One cadence per source. Only confirmed native positions can lift resume
/// protection. A background page flushes its own target independently of the
/// currently bound decoder and never advances the current source's clock.
final class PlaybackProgress {
  PlaybackProgress(this.report);
  final ReportProgress report;
  ProgressVideo? _target;
  ProgressVideo? get target => _target;
  PlaybackResume _resume = PlaybackResume();
  PlaybackResume get resume => _resume;
  int _last = 0;

  void bind(ProgressVideo? target, {PlaybackResume? resume}) {
    _target = target;
    _resume = resume ?? PlaybackResume();
    _last = 0;
  }

  void anchor(Duration position) => _last = position.inSeconds;

  Future<void>? tick(
    int seconds, {
    ProgressEvent event = ProgressEvent.position,
  }) {
    final video = _target;
    if (video == null || !video.reportable || _resume.pendingTarget != null) {
      return null;
    }
    if (event == ProgressEvent.finished) return report(video, -1);
    if (seconds <= 0 ||
        seconds - _last < (event == ProgressEvent.position ? 5 : 2)) {
      return null;
    }
    _last = seconds;
    return report(video, seconds);
  }

  Future<void>? flush({
    required ProgressVideo video,
    required PlaybackResume resume,
    required Duration position,
    int? durationMs,
  }) {
    if (!video.reportable ||
        resume.pendingTarget != null ||
        position <= Duration.zero) {
      return null;
    }
    final finished =
        durationMs != null &&
        durationMs > 0 &&
        (durationMs - position.inMilliseconds).abs() <= 1000;
    if (!finished && position.inSeconds == 0) return null;
    return report(video, finished ? -1 : position.inSeconds);
  }
}
