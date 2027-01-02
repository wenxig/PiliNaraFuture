/// Playback uses zero-based segment indices. Only the wire API starts at 1.
abstract final class DanmakuSegment {
  static const milliseconds = 6 * Duration.millisecondsPerMinute;
  static int indexAt(int millisecondsFromStart) =>
      millisecondsFromStart <= 0 ? 0 : millisecondsFromStart ~/ milliseconds;
  static int count(int durationMs) =>
      durationMs <= 0 ? 0 : indexAt(durationMs - 1) + 1;
}
