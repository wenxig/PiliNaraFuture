import 'dart:async';
import 'dart:ui' show AppLifecycleState;

import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/observability/recording.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Bound to one decoder. The stream and every command must refer to the
/// same player even if ownership changes while a reopen is in flight.
typedef BackgroundTrack = ({
  bool Function() hasMedia,
  bool Function() hasPicture,
  bool Function() hasVideoTrack,
  bool Function() canReopen,
  Stream<Object?> changes,
  void Function(bool visible) select,
  void Function() restoreSettings,
  Future<bool> Function(bool Function() current) reopen,
});

enum _Mode { idle, waiting, automatic, manual }

/// Owns the background countdown and exactly one attempt to restore video.
/// A manual audio selection lasts across lifecycle changes. Automatic audio
/// yields to the foreground or a system PiP window.
final class BackgroundAudio {
  BackgroundAudio({
    required this._enabled,
    required this._eligible,
    required this._inPip,
    required this._live,
    required this._output,
    required this._reload,
    required this._onError,
    this._observe,
  });

  final bool Function() _enabled, _eligible, _inPip, _live;
  final BackgroundTrack? Function() _output;
  final Future<void>? Function() _reload;
  final void Function(Object error) _onError;
  final TraceSpan? Function(Operation)? _observe;

  final _audio = signal(false);
  final _switching = signal(false);
  ReadonlySignal<bool> get audioOnly => _audio;
  ReadonlySignal<bool> get suppressBuffering => _switching;
  bool get automatic => _mode == _Mode.automatic;

  var _mode = _Mode.idle;
  var _closed = false;
  var _reopened = false;
  var _restoring = false;
  final _restore = LatestIntent();
  int _source = 0;
  AppLifecycleState? _lifecycle;
  Timer? _countdown;
  Completer<bool>? _picture;

  /// Use the owning room or video when the source needs another request.
  /// A tap always acts on the current mode, even before the next rebuild.
  Future<void> toggleManual() async {
    if (_closed) return;
    final output = _output();
    if (output == null) return;
    _cancelCountdown();
    _interrupt();
    final source = _source;
    final previous = _audio.peek();
    final next = previous ? _Mode.idle : _Mode.manual;
    _set(next);
    try {
      if (_live() || (previous && !output.hasVideoTrack())) {
        final load = _reload();
        if (load == null) {
          _set(previous ? .manual : .idle);
          return;
        }
        await load;
      } else {
        output.select(previous);
        if (previous) output.restoreSettings();
      }
    } catch (error) {
      if (!_closed && source == _source && _mode == next) {
        _set(previous ? .manual : .idle);
      }
      _onError(error);
    }
  }

  void _set(_Mode mode) {
    _mode = mode;
    _reopened = false;
    _audio.value = mode == .automatic || mode == .manual;
  }

  void _cancelCountdown() {
    _countdown?.cancel();
    _countdown = null;
    if (_mode == .waiting) _mode = .idle;
  }

  void settingsChanged() {
    if (_closed || _enabled()) return;
    _cancelCountdown();
    if (automatic) unawaited(_restoreVideo());
  }

  void lifecycle(AppLifecycleState state) {
    if (_closed) return;
    _lifecycle = state;
    switch (state) {
      case .paused:
      case .hidden:
        _background();
      case .resumed:
        _foreground();
      case .inactive:
        break;
      case .detached:
        _cancelCountdown();
        _interrupt();
    }
  }

  void pipChanged(bool active) {
    if (_closed) return;
    if (_lifecycle == .detached) {
      _cancelCountdown();
    } else if (active || _lifecycle == .resumed) {
      _foreground();
    } else {
      _background();
    }
  }

  void _foreground() {
    _cancelCountdown();
    if (automatic) unawaited(_restoreVideo());
  }

  bool get _canStart => !_closed && _enabled() && !_inPip() && _eligible();

  void _background() {
    if (_inPip()) {
      _foreground();
      return;
    }
    if (_mode == .manual) return;
    if (automatic) {
      if (_restoring && _enabled()) _returnToBackground();
      return;
    }
    if (!_canStart) {
      _cancelCountdown();
      return;
    }
    // A mobile background transition can send hidden and then paused.
    // Count once, starting with the first event.
    if (_countdown != null) return;
    _mode = .waiting;
    _countdown = Timer(const Duration(seconds: 10), _enter);
  }

  Future<void> _enter() async {
    _countdown = null;
    if (_closed || _mode != .waiting) return;
    if (!_canStart) {
      _mode = .idle;
      return;
    }
    final output = _output();
    if (output == null) {
      _mode = .idle;
      return;
    }
    final source = _source;
    _set(.automatic);
    try {
      if (_live()) {
        final load = _reload();
        if (load == null) _set(.idle);
        await load;
      } else {
        output.select(false);
      }
    } catch (error) {
      if (source == _source && automatic) _set(.idle);
      _onError(error);
    }
  }

  void _returnToBackground() {
    _interrupt();
    final output = _output();
    if (output == null || output.hasPicture()) {
      _set(.idle);
      _background();
      return;
    }
    _audio.value = true;
    try {
      output.select(false);
    } catch (error) {
      _set(.idle);
      _onError(error);
    }
  }

  Future<void> _restoreVideo() async {
    if (_restoring || !automatic || _closed || _lifecycle == .detached) return;
    final current = _restore.begin();
    _restoring = true;
    final span = _observe?.call(.mediaRestoreVideo);
    _switching.value = !_live() && !_reopened;
    Future<Outcome> restore() async {
      final track = _output();
      if (!_switching.peek() || track == null || !track.hasMedia()) {
        return _reloadVideo();
      }
      _audio.value = false;
      try {
        // A stale frame can remain in videoParams after hiding the track.
        // Require a fresh event and subscribe before the first command.
        final ready = await _wait(track, select: true);
        if (!current()) return .cancelled;
        if (ready || !track.canReopen()) return _complete();
      } catch (_) {
        if (!current()) return .cancelled;
        return _reloadVideo();
      }

      final source = _source;
      try {
        final reopened = await track.reopen(current);
        if (!current()) {
          if (reopened && source == _source && automatic && _audio.peek()) {
            track.select(false);
          }
          return .cancelled;
        }
        if (reopened) {
          track.restoreSettings();
          final ready = track.hasPicture() || await _wait(track);
          if (!current()) return .cancelled;
          if (ready) return _complete();
        }
      } catch (_) {
        // A failed reopen can still be recovered by reloading this owner.
      }
      if (!current()) return .cancelled;
      if (track.canReopen()) return _reloadVideo();
      return _complete();
    }

    var outcome = Outcome.failed;
    try {
      outcome = await (span?.run(restore) ?? restore());
    } catch (error) {
      if (current()) _set(.idle);
      _onError(error);
    } finally {
      span?.end(outcome);
      if (current()) {
        _restoring = false;
        _switching.value = false;
      }
    }
  }

  Outcome _complete() {
    _set(.idle);
    return .success;
  }

  Future<Outcome> _reloadVideo() async {
    _switching.value = false;
    _set(.idle);
    final load = _reload();
    if (load == null) return .cancelled;
    await load;
    return .success;
  }

  Future<bool> _wait(BackgroundTrack track, {bool select = false}) async {
    final ready = _picture = Completer<bool>();
    void finish(bool result) {
      if (!ready.isCompleted) ready.complete(result);
    }

    final deadline = Timer(const Duration(seconds: 4), () => finish(false));
    StreamSubscription<Object?>? subscription;
    try {
      subscription = track.changes.listen(
        (_) {
          if (!ready.isCompleted && track.hasPicture()) finish(true);
        },
        onError: (Object _) => finish(false),
        onDone: () => finish(false),
      );
      if (select) {
        track.select(true);
        track.restoreSettings();
      }
      return await ready.future;
    } finally {
      deadline.cancel();
      if (identical(_picture, ready)) _picture = null;
      // cancel() detaches immediately. Its cleanup future belongs to the
      // stream provider and must never block the next recovery command.
      unawaited(subscription?.cancel().catchError(_onError));
    }
  }

  void _interrupt() {
    _restore.cancel();
    _restoring = false;
    _switching.value = false;
    final ready = _picture;
    _picture = null;
    if (ready != null && !ready.isCompleted) ready.complete(false);
  }

  /// Revoke pending work before a new owner or source can use the decoder.
  /// A source opened with video disabled needs a full reload on return.
  void handoff() {
    _source++;
    _cancelCountdown();
    _interrupt();
    if (automatic && !_audio.peek()) _set(.idle);
  }

  void sourceChanged({required bool leavingLive}) {
    if (_closed) return;
    handoff();
    if (leavingLive) {
      _set(.idle);
    } else if (automatic) {
      _reopened = true;
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    handoff();
    _set(.idle);
  }
}
