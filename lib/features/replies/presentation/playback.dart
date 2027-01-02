import 'dart:ui' show Image;

/// The editor and reply rows may outlive the playing item. Each operation
/// rechecks that it still belongs to the same playback session.
final class ReplyPlayback {
  const ReplyPlayback({
    required this.active,
    required this.durationMs,
    required this.position,
    required this.seek,
    this._capture,
  });

  final bool Function() active;
  final int Function() durationMs;
  final Duration Function() position;
  final void Function(Duration) seek;
  final Future<Image?>? Function()? _capture;

  bool get supportsImages => _capture != null;

  bool accepts(int seconds) =>
      seconds >= 0 && active() && seconds <= durationMs() ~/ 1000;

  bool jump(int seconds) {
    if (!accepts(seconds)) return false;
    seek(Duration(seconds: seconds));
    return true;
  }

  Duration? get timestamp => active() ? position() : null;

  Future<Image?> capture() async {
    if (!active()) return null;
    final image = await _capture?.call();
    if (active()) return image;
    image?.dispose();
    return null;
  }
}
