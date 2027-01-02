// Relative counters for one progress-bar gesture. No user or media identifiers.
import 'package:pilinarafuture/playback/danmaku_clock.dart';

final class ScrubTrace {
  ScrubTrace(this.originMs, {required this.paused, required this.full});
  final int originMs;
  final bool paused, full;
  int _count = 0, _changes = 0, _up = 0, _down = 0;
  bool cancelled = false;
  int? _last, _target;

  void observe(DanmakuTime value) {
    if (value.preview) {
      final last = _last;
      if (last != null && last != value.ms) {
        if (value.ms > last) {
          _up++;
        } else {
          _down++;
        }
      }
      _last = value.ms;
      _count++;
    } else if (value.replace) {
      _changes++;
      _target = value.ms;
    }
  }

  Map<String, Object?> result({
    required int mediaMs,
    required int seeks,
    required bool previewing,
    required bool playing,
  }) => {
    'full': full,
    'paused': paused,
    'originMs': originMs,
    'cancelled': cancelled,
    'previewFrames': _count,
    'increasing': _up,
    'decreasing': _down,
    'lastPreviewMs': _last,
    'updates': _changes,
    'targetMs': _target,
    'mediaMs': mediaMs,
    'seeks': seeks,
    'previewing': previewing,
    'playing': playing,
  };
}
