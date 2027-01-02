import 'dart:async';

typedef LifecycleTask = FutureOr<void> Function();

/// Owns application-wide work independently of the visible navigator stack.
/// Pausing and detaching are reversible. Only root teardown and explicit quit
/// release resources. Each step runs once, even when two exit paths race.
final class AppLifetime {
  AppLifetime({
    required this._flush,
    required this._resume,
    required Map<String, LifecycleTask> release,
    required this._exit,
    required this._onFailure,
  }) : _release = Map.unmodifiable(release);

  final LifecycleTask _flush, _resume, _exit;
  final Map<String, LifecycleTask> _release;
  final FutureOr<void> Function(String, Type) _onFailure;
  Future<void>? _closing;
  Future<void>? _quitting;
  final _pending = <Future<void>>{};

  Future<void> background() => _run('flush', _flush);
  Future<void> resume() => _run('resume', _resume);

  Future<void> _run(String name, LifecycleTask work) {
    if (_closing case final closing?) return closing;
    final result = Completer<void>();
    _pending.add(result.future);
    result.complete(
      _attempt(name, work).whenComplete(() {
        _pending.remove(result.future);
      }),
    );
    return result.future;
  }

  /// A failing logger or cache compaction must not suppress the final writes
  /// to another store. Only the step name and error type leave this class.
  Future<void> _attempt(String name, LifecycleTask work) async {
    try {
      await work();
    } catch (error) {
      try {
        await _onFailure(name, error.runtimeType);
      } catch (_) {
        // Logging is a separate, optional resource.
      }
    }
  }

  Future<void> close() {
    if (_closing case final pending?) return pending;
    final result = Completer<void>();
    _closing = result.future;
    result.complete(_releaseAll());
    return result.future;
  }

  Future<void> _releaseAll() async {
    await Future.wait(_pending);
    for (final step in _release.entries) {
      await _attempt(step.key, step.value);
    }
  }

  Future<void> quit() => _quitting ??= close().then((_) => _exit());
}
