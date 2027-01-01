/// Pause only a playing decoder. A command issued while hidden, a replaced
/// source or a new owner revokes the permission to resume.
typedef PausePermission = bool Function();

final class WindowPlayback {
  WindowPlayback({
    required this.pause,
    required this.resume,
    required this.onError,
  });

  final Future<PausePermission?>? Function() pause;
  final Future<void>? Function() resume;
  final void Function(Type) onError;
  Future<PausePermission?>? _pending;
  bool _hidden = false;

  void hide() {
    if (_hidden) return;
    _hidden = true;
    _pending ??= _pause();
  }

  Future<PausePermission?> _pause() async {
    try {
      return await pause();
    } catch (error) {
      onError(error.runtimeType);
      return null;
    }
  }

  Future<void> show() async {
    if (!_hidden) return;
    _hidden = false;
    final pending = _pending;
    if (pending == null) return;
    final allowed = await pending;
    if (_hidden || !identical(pending, _pending)) return;
    _pending = null;
    if (allowed?.call() != true) return;
    try {
      await resume();
    } catch (error) {
      onError(error.runtimeType);
    }
  }

  void cancel() {
    _hidden = false;
    _pending = null;
  }
}
