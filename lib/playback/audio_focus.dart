import 'dart:async';

import 'package:audio_session/audio_session.dart';

import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';

final class AudioFocus {
  AudioFocus(
    this._media, {
    required this._mix,
    required this._failed,
  }) {
    _ready = _open();
    _observe(_ready);
  }

  final ActiveMedia _media;
  final bool Function() _mix;
  final void Function(Object) _failed;
  final _listeners = <StreamSubscription<Object?>>[];
  late AudioSession _session;
  late final Future<void> _ready;
  Future<void> _operations = Future.value();
  Future<void>? _closing;

  void _observe(Future<void>? operation) {
    unawaited(operation?.catchError(_failed));
  }

  Future<T> _queue<T>(Future<T> Function() operation) {
    final next = _operations.then((_) => _ready).then((_) => operation());
    _operations = next.then<void>(
      (_) {},
      onError: (Object error, StackTrace _) => _failed(error),
    );
    return next;
  }

  /// Prepare before touching the decoder. Recheck when focus becomes
  /// available, including time spent waiting for previous platform calls.
  Future<bool> Function()? prepare(MediaOwner? caller, {required bool active}) {
    if (_closing != null) return null;
    final current = _media.beginCommand(caller);
    if (current == null) return null;
    return () => _queue(() async {
      if (_closing != null || !current()) return false;
      if (active && _mixOnAndroid) return true;
      final applied = await _session.setActive(active);
      return applied && current();
    });
  }

  bool get _mixOnAndroid => PlatformUtils.isAndroid && _mix();

  Future<void> _configureSession() async {
    if (_mix() && PlatformUtils.isIOS) {
      await _session.configure(
        const AudioSessionConfiguration(
          avAudioSessionCategory: AVAudioSessionCategory.playback,
          avAudioSessionCategoryOptions:
              AVAudioSessionCategoryOptions.mixWithOthers,
          avAudioSessionMode: AVAudioSessionMode.defaultMode,
          avAudioSessionRouteSharingPolicy:
              AVAudioSessionRouteSharingPolicy.defaultPolicy,
          avAudioSessionSetActiveOptions: AVAudioSessionSetActiveOptions.none,
        ),
      );
    } else {
      await _session.configure(const AudioSessionConfiguration.music());
    }
  }

  Future<void> reconfigure() {
    if (_closing != null) return Future.value();
    return _queue(() async {
      if (!PlatformUtils.isIOS && !PlatformUtils.isAndroid) return;
      _media.forgetInterruption();
      await _session.setActive(false);
      if (_mixOnAndroid) {
        await _media.transport.duck?.call(false);
        return;
      }
      if (PlatformUtils.isIOS) await _configureSession();
      if (_media.transport.isPlaying()) await _session.setActive(true);
    });
  }

  Future<void> _open() async {
    _session = await AudioSession.instance;
    await _configureSession();
    if (_closing != null) return;
    _listeners
      ..add(_session.interruptionEventStream.listen(_onInterrupted))
      ..add(
        _session.becomingNoisyEventStream.listen((_) {
          _media.forgetInterruption();
          _observe(_media.transport.pause());
        }),
      );
  }

  void _onInterrupted(AudioInterruptionEvent event) {
    if (_closing != null || _mixOnAndroid) return;
    if (event.type == AudioInterruptionType.duck) {
      final current = _media.transport;
      if (!event.begin || current.isPlaying()) {
        _observe(current.duck?.call(event.begin));
      }
    } else if (event.begin) {
      if (PlatformUtils.isIOS &&
          _mix() &&
          event.type == AudioInterruptionType.pause) {
        return;
      }
      _observe(_media.interrupt());
    } else {
      _observe(
        _media.endInterruption(
          resume: event.type == AudioInterruptionType.pause,
        ),
      );
    }
  }

  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _media.forgetInterruption();
    await Future.wait(_listeners.map((listener) => listener.cancel()));
    _listeners.clear();
    await _operations;
    await _ready;
    await _session.setActive(false);
  }
}
