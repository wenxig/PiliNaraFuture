import 'package:audio_service/audio_service.dart';

import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/status.dart';

typedef MediaTrack = ({MediaOwner owner, MediaItem item});
typedef _Progress = ({
  PlayerStatus status,
  bool buffering,
  bool live,
  Duration position,
  double speed,
});

class SystemControls extends BaseAudioHandler with SeekHandler {
  SystemControls(
    this._media, {
    required bool enableBackgroundPlay,
    this._updatePip,
  }) : _enabled = enableBackgroundPlay;

  final ActiveMedia _media;
  final void Function(bool live, bool playing)? _updatePip;
  // A page can deliver metadata synchronously before taking over the player.
  // Covered pages keep their metadata without being retained by the service.
  final _items = Expando<MediaItem>();
  MediaOwner? get owner => _media.owner;
  _Progress? _progress;
  (_Progress, bool)? _published;
  bool _enabled;

  bool get enableBackgroundPlay => _enabled;
  set enableBackgroundPlay(bool enabled) {
    if (_enabled == enabled) return;
    _enabled = enabled;
    _published = null;
    if (!enabled) {
      _resetNotification();
    } else if (owner case final current?) {
      _show(_items[current]);
    }
  }

  void activate(MediaOwner session) {
    if (!_media.activate(session)) return;
    if (!playbackState.isClosed &&
        playbackState.value.processingState != AudioProcessingState.idle) {
      playbackState.add(PlaybackState(processingState: .idle));
    }
    _published = null;
    _progress = null;
    _show(_items[session]);
  }

  bool release(MediaOwner session) {
    _items[session] = null;
    if (!_media.release(session)) return false;
    _published = null;
    _progress = null;
    _resetNotification();
    return true;
  }

  void publish(MediaTrack track) {
    _items[track.owner] = track.item;
    if (identical(owner, track.owner)) _show(track.item);
  }

  void _show(MediaItem? item) {
    if (!_enabled || mediaItem.isClosed) return;
    mediaItem.add(item);
    _published = null;
    if (item != null) _publishProgress();
  }

  void _resetNotification() {
    if (!mediaItem.isClosed) mediaItem.add(null);
    if (playbackState.isClosed) return;
    if (playbackState.value.processingState == AudioProcessingState.idle) {
      playbackState.add(
        PlaybackState(processingState: .completed, playing: false),
      );
    }
    playbackState.add(PlaybackState(processingState: .idle, playing: false));
  }

  @override
  Future<void> skipToNext() async => owner?.playlist?.next();

  @override
  Future<void> skipToPrevious() async => owner?.playlist?.previous();

  @override
  Future<void> play() async {
    _media.forgetInterruption();
    await _media.transport.play();
  }

  @override
  Future<void> pause() async {
    _media.forgetInterruption();
    await _media.transport.pause();
  }

  @override
  Future<void> stop() async {
    final current = _media.beginCommand(owner)!;
    await _media.transport.stop?.call();
    if (current()) await super.stop();
  }

  @override
  Future<void> seek(Duration position) async => _media.transport.seek(position);

  @override
  Future<void> customAction(String name, [Map<String, dynamic>? extras]) async {
    final room = owner?.room;
    if (room == null) return;
    switch (name) {
      case 'ACTION_DM':
        room.toggleDanmaku();
      case 'ACTION_REFRESH':
        await room.refresh();
    }
  }

  void update(
    MediaOwner? session,
    PlayerStatus status,
    bool buffering,
    bool live, {
    required Duration position,
    required double speed,
  }) {
    if (session == null || !identical(session, owner)) return;
    _progress = (
      status: status,
      buffering: buffering,
      live: live,
      position: position,
      speed: speed,
    );
    _publishProgress();
  }

  void _publishProgress() {
    final progress = _progress;
    if (!_enabled ||
        progress == null ||
        mediaItem.value == null ||
        playbackState.isClosed) {
      return;
    }
    final hasEpisodes = owner?.playlist?.hasEpisodes() ?? false;
    final next = (progress, hasEpisodes);
    if (_published == next) return;
    _published = next;
    final (:status, :buffering, live: isLive, :position, :speed) = progress;
    final playing = status.isPlaying || (status.isPaused && buffering);
    final AudioProcessingState processing = status.isCompleted
        ? .completed
        : (buffering ? .buffering : .ready);
    final controls = <MediaControl>[
      if (isLive) _refresh,
      if (!isLive && hasEpisodes) MediaControl.skipToPrevious,
      if (!isLive) _rewind,
      if (playing) _pause else _play,
      if (!isLive) _fastForward,
      if (!isLive && hasEpisodes) MediaControl.skipToNext,
      if (isLive) _dm,
    ];
    // Both live and VOD reserve one action on each side of play / pause.
    final center = controls.length ~/ 2;
    playbackState.add(
      playbackState.value.copyWith(
        processingState: processing,
        updatePosition: position,
        speed: speed,
        controls: controls,
        androidCompactActionIndices: [center - 1, center, center + 1],
        playing: playing,
        systemActions: {
          MediaAction.seek,
          if (!isLive && hasEpisodes) MediaAction.skipToPrevious,
          if (!isLive) MediaAction.rewind,
          if (!isLive) MediaAction.fastForward,
          if (!isLive && hasEpisodes) MediaAction.skipToNext,
        },
      ),
    );
    _updatePip?.call(isLive, playing);
  }
}

const _refresh = MediaControl(
  androidIcon: 'drawable/ic_player_refresh',
  label: 'Refresh',
  action: .custom,
  customAction: CustomMediaAction(name: 'ACTION_REFRESH'),
);

const _dm = MediaControl(
  androidIcon: 'drawable/ic_state_danmaku',
  label: 'Danmaku',
  action: .custom,
  customAction: CustomMediaAction(name: 'ACTION_DM'),
);

const _play = MediaControl(
  androidIcon: 'drawable/ic_player_play',
  label: 'Play',
  action: .play,
);

const _pause = MediaControl(
  androidIcon: 'drawable/ic_player_pause',
  label: 'Pause',
  action: .pause,
);

const _rewind = MediaControl(
  androidIcon: 'drawable/ic_player_rewind_10s',
  label: 'Rewind',
  action: .rewind,
);

const _fastForward = MediaControl(
  androidIcon: 'drawable/ic_player_fast_forward_10s',
  label: 'Fast Forward',
  action: .fastForward,
);
