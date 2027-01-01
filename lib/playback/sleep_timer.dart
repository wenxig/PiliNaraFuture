import 'dart:async';

import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/state/signals.dart';

enum SleepAction { pause, exit }

enum SleepPhase { idle, counting, waiting, deferred }

/// Unique to a single article replacement. Holding the key does not retain
/// the page, the old player, its callbacks, or the user's article.
final class SleepTransfer {
  SleepTransfer._();
}

typedef SleepSchedule = ({int minutes, Duration deadline, SleepPhase phase});

/// One countdown follows the foreground playback owner. A completion from an
/// old player can never consume a newer player's "finish this item" request.
final class PlaybackTimer {
  PlaybackTimer({Duration Function()? elapsed})
    : _elapsed = elapsed ?? _clock();

  static Duration Function() _clock() {
    final watch = Stopwatch()..start();
    return () => watch.elapsed;
  }

  static const _idle = (
    minutes: 0,
    deadline: Duration.zero,
    phase: SleepPhase.idle,
  );
  final Duration Function() _elapsed;
  final _state = signal<SleepSchedule>(_idle);
  ReadonlySignal<SleepSchedule> get state => _state;
  final action = signal(SleepAction.pause);
  final waitForEnd = signal(false);

  Timer? _timer;
  SleepTransfer? _transfer;
  MediaOwner? _owner;
  bool _audioOnly = false;
  PlaybackTransport? _video;
  Future<void>? Function()? _flush;
  Future<void> Function()? _exit;
  void Function()? _paused;
  void Function(Type)? _failed;
  int _revision = 0;

  void connect({
    required PlaybackTransport video,
    required Future<void>? Function() flush,
    required Future<void> Function() exit,
    required void Function() paused,
    required void Function(Type) failed,
  }) {
    _video = video;
    _flush = flush;
    _exit = exit;
    _paused = paused;
    _failed = failed;
  }

  bool get active => _state.peek().phase != SleepPhase.idle;
  Duration get remaining {
    final entry = _state.peek();
    if (entry.phase != SleepPhase.counting) return Duration.zero;
    final left = entry.deadline - _elapsed();
    return left.isNegative ? Duration.zero : left;
  }

  void attach(MediaOwner owner, {SleepTransfer? transfer}) {
    if (identical(_owner, owner)) return;
    _revision++;
    final handingOff = _transfer != null && identical(_transfer, transfer);
    if (active &&
        !handingOff &&
        (_transfer != null ||
            _audioOnly && (_owner != null || owner.audio == null) ||
            _state.peek().phase == SleepPhase.waiting)) {
      reset();
    }
    _owner = owner;
  }

  void detach(MediaOwner owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    if (active &&
        _transfer == null &&
        (owner.audio != null || _state.peek().phase == SleepPhase.waiting)) {
      reset();
    }
  }

  void start(int minutes, {bool audio = false}) {
    if (minutes <= 0) {
      reset();
      return;
    }
    _cancel();
    _audioOnly = audio;
    final duration = Duration(minutes: minutes);
    _timer = Timer(duration, _expire);
    _state.value = (
      minutes: minutes,
      deadline: _elapsed() + duration,
      phase: SleepPhase.counting,
    );
  }

  void _cancel() {
    _revision++;
    _timer?.cancel();
    _timer = null;
    _transfer = null;
    _audioOnly = false;
  }

  void reset() {
    _cancel();
    _state.value = _idle;
  }

  void close() {
    reset();
    _owner = null;
    _video = null;
    _flush = null;
    _exit = null;
    _paused = null;
    _failed = null;
  }

  void _setPhase(SleepPhase phase) {
    final current = _state.peek();
    _state.value = (
      minutes: current.minutes,
      deadline: current.deadline,
      phase: phase,
    );
  }

  PlaybackTransport? get _transport =>
      _owner?.audio ?? (_audioOnly || _owner == null ? null : _video);

  void _expire() {
    _timer = null;
    if (_transfer != null) {
      _setPhase(SleepPhase.deferred);
      return;
    }
    final transport = _transport;
    if (_audioOnly && transport == null) {
      reset();
      return;
    }
    final playing = transport?.isPlaying() ?? false;
    if (playing && _owner?.room == null && waitForEnd.peek()) {
      _setPhase(SleepPhase.waiting);
    } else if (!playing && action.peek() == SleepAction.pause) {
      reset();
    } else {
      _finish(pause: true);
    }
  }

  /// Return true only if this completion should suppress auto-advance.
  bool complete(MediaOwner? owner) {
    if (owner == null ||
        !identical(_owner, owner) ||
        _transfer != null ||
        _state.peek().phase != SleepPhase.waiting) {
      return false;
    }
    _finish(pause: false);
    return true;
  }

  void _finish({required bool pause}) {
    final transport = _transport;
    final video = _owner != null && _owner!.audio == null;
    final selected = action.peek();
    reset();
    final revision = _revision;
    if (selected == SleepAction.pause) {
      unawaited(_pause(pause ? transport : null, revision));
    } else {
      unawaited(_quit(video, revision));
    }
  }

  Future<void> _pause(PlaybackTransport? transport, int revision) async {
    try {
      if (transport != null) await transport.pause();
      if (revision == _revision) _paused?.call();
    } catch (error) {
      _failed?.call(error.runtimeType);
    }
  }

  Future<void> _quit(bool video, int revision) async {
    try {
      if (video) await _flush?.call();
    } catch (error) {
      _failed?.call(error.runtimeType);
    }
    if (revision != _revision) return;
    try {
      await _exit?.call();
    } catch (error) {
      _failed?.call(error.runtimeType);
    }
  }

  SleepTransfer? beginTransfer(MediaOwner owner) {
    if (!active ||
        owner.audio == null ||
        !identical(_owner, owner) ||
        _transfer != null) {
      return null;
    }
    return _transfer = SleepTransfer._();
  }

  /// On arrival, the new controller must publish its intention to play
  /// before handing over a deadline that elapsed while it was loading.
  void resumeTransfer(
    SleepTransfer? key,
    MediaOwner owner, {
    bool replaced = true,
  }) {
    if (key == null ||
        !identical(key, _transfer) ||
        !identical(owner, _owner)) {
      return;
    }
    _transfer = null;
    if (_state.peek().phase == SleepPhase.deferred) {
      _expire();
    } else if (replaced && _state.peek().phase == SleepPhase.waiting) {
      _finish(pause: true);
    }
  }

  void abandon(SleepTransfer? key) {
    if (key != null && identical(key, _transfer)) reset();
  }
}
