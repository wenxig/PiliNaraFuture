import 'package:pilinarafuture/playback/session.dart';

/// A short clip borrowed by a gallery or a profile cover. The host owns the
/// surface but can only replace the source through this player.
abstract interface class PreviewPlayer<T extends Object> {
  T get surface;
  Future<void> openPaused(String url);
  Future<void> play();
  Future<void> pause();
  Future<void> mute(bool muted);
  Future<void> dispose();
}

/// One serialized decoder per visible preview. Selection, lifecycle and sound
/// changes all converge to the latest request even during a slow native open.
/// Selecting a still image retires the decoder.
final class PreviewSession<T extends Object> {
  PreviewSession({
    required this.create,
    required this.publish,
    this._muted = false,
    this._foreground = true,
  });

  final Future<PreviewPlayer<T>> Function() create;
  final void Function(T? surface) publish;
  final _session = PlaybackSession();
  PreviewPlayer<T>? _player;
  String? _source, _loaded;
  bool _foreground, _muted;
  bool? _appliedMute;
  bool _playing = false, _visible = false, _closed = false;
  Future<void>? _closing;

  Future<void> select(String? url) {
    if (_closed) return Future.value();
    _source = url;
    if (_visible && _loaded != url) _hide();
    return _update();
  }

  Future<void> setForeground(bool active) {
    if (_closed || _foreground == active) return Future.value();
    _foreground = active;
    return _update();
  }

  Future<void> setMuted(bool muted) {
    if (_closed || _muted == muted) return Future.value();
    _muted = muted;
    return _update();
  }

  void _hide() {
    if (!_visible) return;
    _visible = false;
    publish(null);
  }

  Future<void> _update() async {
    await _session.open(
      autoplay: _foreground,
      prepare: (load) async {
        try {
          await _apply(load);
        } catch (_) {
          // A failed native operation must not leave the previous audio playing.
          if (!_closed) _hide();
          await _release();
          return;
        }
        if (load.current &&
            !_closed &&
            !_visible &&
            _loaded != null &&
            _loaded == _source) {
          _visible = true;
          publish(_player!.surface);
        }
      },
    );
  }

  Future<void> _apply(SourceLoad load) async {
    final url = _source;
    if (url == null || url.isEmpty) return _release();
    if (_player == null && !_foreground) return;
    final player = _player ??= await create();
    if (!load.current) return;
    if (_loaded != url) {
      if (_playing) {
        await player.pause();
        _playing = false;
        if (!load.current) return;
      }
      if (!load.autoplay) return;
      await player.openPaused(url);
      _loaded = url;
      if (!load.current) return;
    }
    final muted = _muted;
    if (_appliedMute != muted) {
      await player.mute(muted);
      _appliedMute = muted;
      if (!load.current) return;
    }
    if (_playing != load.autoplay) {
      await (load.autoplay ? player.play() : player.pause());
      _playing = load.autoplay;
      if (!load.current) return;
    }
  }

  Future<void> _release() async {
    final player = _player;
    _player = null;
    _loaded = null;
    _appliedMute = null;
    _playing = false;
    try {
      await player?.dispose();
    } catch (_) {
      // The decoder is no longer reachable even if a platform has shut down.
    }
  }

  Future<void> close() => _closing ??= _close();
  Future<void> _close() async {
    _closed = true;
    _visible = false;
    _source = null;
    try {
      await _update();
    } finally {
      _session.close();
    }
  }
}
