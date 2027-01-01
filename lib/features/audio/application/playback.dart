import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/audio/application/queue.dart';
import 'package:pilinarafuture/features/audio/application/source.dart';
import 'package:pilinarafuture/playback/session.dart';

typedef _Checkpoint = ({ListenSource file, Duration position, bool playing});

/// URL requests may overlap. Only the latest successful resolution can use
/// the decoder, and only one native open may be running at a time.
final class AudioPlayback {
  AudioPlayback({
    required this.queue,
    required this.session,
    required this.resolve,
    required this.prepare,
    required this.position,
    required this.playing,
    required this.ready,
    required this.play,
    required this.failed,
  });
  final AudioQueue queue;
  final PlaybackSession session;
  final ResolveAudio resolve;
  final Future<void> Function(SourceLoad, ListenSource, Duration?) prepare;
  final Duration Function() position;
  final bool Function() playing;
  final void Function(ListenSource, {required bool changed}) ready;
  final Future<void> Function() play;
  final void Function(Failure) failed;

  final _requests = LatestIntent();
  bool _closed = false;
  bool _waiting = false;
  bool get waiting => _waiting;
  bool? _manual;
  bool get wantsPlay => _manual ?? true;
  ListenSource? _active;
  _Checkpoint? _restore;
  bool _replacing = false;
  bool get replacing => _replacing;
  bool _retry = false;
  bool get needsRetry => _retry;
  Duration? _start;

  bool Function() command(bool playing) {
    if (_waiting) _manual = playing;
    return session.command(playing: playing);
  }

  Future<void> start({ListenSource? source, Duration? start}) {
    _start = start;
    return _load(null, source);
  }

  Future<void> retry() =>
      _retry && !_waiting ? _load(null, null) : Future.value();

  Future<void> select(AudioTrack selection) {
    if (!queue.isPending(selection)) return Future.value();
    return _load(selection, null);
  }

  Future<void> _load(AudioTrack? selection, ListenSource? direct) async {
    if (_closed) return;
    final current = _requests.begin();
    if (session.processing) session.handoff();
    _waiting = true;
    _manual = null;

    final ListenSource source;
    final SourceLoad? opened;
    try {
      source = direct ?? (await resolve(selection ?? queue.current)).data;
      if (!current()) return;
      opened = await session.open(
        autoplay: wantsPlay,
        prepare: (load) async {
          if (!current()) return;
          if (_active case final file?) {
            _restore ??= (file: file, position: position(), playing: playing());
          }
          // Suppress progress from a decoder that is no longer guaranteed
          // to be playing the original video, including its initial zero tick.
          _replacing = true;
          await prepare(load, source, selection == null ? _start : null);
        },
      );
    } catch (error) {
      if (current()) {
        await _recover(
          selection,
          current,
          error is Failure
              ? error
              : const Failure(null, kind: FailureKind.unavailable),
        );
      }
      return;
    }
    if (!current() || opened == null || !opened.current) return;
    _restore = null;
    _active = source;
    _start = null;
    _waiting = _replacing = _retry = false;
    if (selection != null && !queue.commit(selection)) return;
    if (!current()) return;
    ready(source, changed: selection != null);
    if (opened.autoplay && current()) await _resume(current);
  }

  Future<void> _resume(bool Function() current) async {
    try {
      await play();
    } catch (_) {
      if (current()) failed(const Failure(null, kind: FailureKind.unavailable));
    }
  }

  Future<void> _recover(
    AudioTrack? selection,
    bool Function() current,
    Failure cause,
  ) async {
    if (selection != null) queue.cancel(selection);
    if (!current()) return;
    bool resume = false;
    final previous = _restore;
    if (previous != null) {
      try {
        final restored = await session.open(
          autoplay: _manual ?? previous.playing,
          prepare: (load) => prepare(load, previous.file, previous.position),
        );
        if (!current() || restored == null || !restored.current) return;
        resume = restored.autoplay;
        ready(previous.file, changed: false);
      } catch (_) {
        if (!current()) return;
        _active = null;
        _start = previous.position;
      }
    }
    if (!current()) return;
    _restore = null;
    _waiting = _replacing = false;
    _retry = _active == null;
    failed(cause);
    if (resume && current()) await _resume(current);
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _requests.cancel();
    _active = null;
    _restore = null;
    _waiting = _replacing = false;
    queue.close();
    session.close();
  }
}
