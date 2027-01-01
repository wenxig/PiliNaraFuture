import 'package:pilinarafuture/playback/window.dart';

/// Pausing for a clip picker is reversible only while both the video and the
/// transport command still belong to this interaction.
final class ClipExport {
  bool _active = false;

  Future<void> run<T extends Object>({
    required bool Function() current,
    required Future<PausePermission?> Function() pause,
    required Future<void> Function() resume,
    required Future<T?> Function() choose,
    required Future<void> Function(T) export,
  }) async {
    if (_active || !current()) return;
    _active = true;
    try {
      final permission = await pause();
      try {
        if (!current()) return;
        final clip = await choose();
        if (clip != null && current()) await export(clip);
      } finally {
        if (current() && permission?.call() == true) {
          await resume();
        }
      }
    } finally {
      _active = false;
    }
  }
}
