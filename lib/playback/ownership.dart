/// Commands directed to the decoder that owns the system media session.
/// Some transports can be idle before their decoder is created.
final class PlaybackTransport {
  const PlaybackTransport({
    required this.isPlaying,
    required this.play,
    required this.pause,
    required this.interrupt,
    required this.seek,
    this.stop,
    this.decoder,
    this.duck,
  });

  final bool Function() isPlaying;
  final Future<void>? Function() play;
  final Future<void>? Function() pause;
  final Future<void>? Function() interrupt;
  final Future<void>? Function(Duration position) seek;
  final Future<void>? Function()? stop;
  final Object? Function()? decoder;
  final Future<void>? Function(bool lower)? duck;
}

typedef PlaylistControls = ({
  bool Function() hasEpisodes,
  void Function() next,
  void Function() previous,
});

typedef RoomControls = ({
  void Function() toggleDanmaku,
  Future<void> Function() refresh,
});

/// One handle per playback session, including the time spent in a mini-player.
/// The tag is for display and deep links. It is never a lookup key.
final class MediaOwner {
  MediaOwner.video(this.tag, {this.playlist}) : room = null, audio = null;

  MediaOwner.live(this.tag, {required RoomControls controls})
    : room = controls,
      playlist = null,
      audio = null;

  MediaOwner.audio(
    this.tag, {
    required PlaybackTransport transport,
    required PlaylistControls controls,
  }) : room = null,
       audio = transport,
       playlist = controls;

  final String tag;
  final PlaylistControls? playlist;
  final RoomControls? room;
  final PlaybackTransport? audio;
}

/// The system has one set of media controls. Changing ownership also revokes
/// an interrupted player's permission to resume, even after an A → B → A swap.
final class ActiveMedia {
  ActiveMedia(this._video);

  final PlaybackTransport _video;
  MediaOwner? _owner;
  MediaOwner? get owner => _owner;
  PlaybackTransport get transport => _owner?.audio ?? _video;
  Object? _pausedDecoder;
  Future<void>? _pendingPause;
  int _revision = 0;

  bool activate(MediaOwner owner) {
    if (identical(_owner, owner)) return false;
    forgetInterruption();
    _owner = owner;
    return true;
  }

  bool release(MediaOwner owner) {
    if (!identical(_owner, owner)) return false;
    forgetInterruption();
    _owner = null;
    return true;
  }

  /// Take a checkpoint before awaiting a native command. An older pause must
  /// neither revoke focus nor resume a different decoder after the await.
  bool Function()? beginCommand(MediaOwner? caller) {
    if (!identical(_owner, caller)) return null;
    forgetInterruption();
    final revision = _revision;
    final decoder = transport.decoder?.call();
    return () =>
        revision == _revision && identical(decoder, transport.decoder?.call());
  }

  void forgetInterruption() {
    _revision++;
    _pendingPause = null;
    _pausedDecoder = null;
  }

  Future<void>? interrupt() {
    final current = transport;
    if (_pendingPause != null || !current.isPlaying()) return null;
    final revision = ++_revision;
    _pausedDecoder = current.decoder?.call();
    final pending = Future<void>.sync(current.interrupt);
    if (_revision == revision) _pendingPause = pending;
    return pending;
  }

  Future<void> endInterruption({required bool resume}) async {
    final pending = _pendingPause;
    if (!resume || pending == null) {
      forgetInterruption();
      return;
    }
    final revision = _revision;
    try {
      await pending;
    } catch (_) {
      if (_revision == revision) forgetInterruption();
      return;
    }
    if (_revision != revision) return;
    final current = transport;
    final same = identical(current.decoder?.call(), _pausedDecoder);
    forgetInterruption();
    if (same && !current.isPlaying()) await current.play();
  }
}
