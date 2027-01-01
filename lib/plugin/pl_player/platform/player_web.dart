// The pinned mpv fork exposes its platform-independent state and events separately.
// ignore_for_file: implementation_imports
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:ui' as ui;

import 'package:media_kit/src/models/playable.dart';
import 'package:media_kit/src/models/subtitle.dart';
import 'package:media_kit/src/models/track.dart';
import 'package:media_kit/src/models/video_params.dart';
import 'package:media_kit/src/player/platform_player.dart';
import 'package:web/web.dart' as web;

import 'package:pilinarafuture/http/browser_relay.dart';

export 'package:media_kit/src/models/playable.dart';
export 'package:media_kit/src/models/player_log.dart';
export 'package:media_kit/src/models/player_state.dart';
export 'package:media_kit/src/models/track.dart';
export 'package:media_kit/src/models/video_params.dart' show VideoParams;
export 'package:media_kit/src/models/subtitle.dart' show Subtitle;
export 'package:media_kit/src/player/platform_player.dart';

typedef NativePlayer = Player;

class Player extends PlatformPlayer {
  static Future<Player> create({
    PlayerConfiguration configuration = const PlayerConfiguration(),
  }) async => Player._(configuration);
  static const apiVersion = 0;
  var _firstFrame = Completer<void>();
  Future<void> get firstFrame => _firstFrame.future;
  final video = web.HTMLVideoElement()..playsInline = true;
  final audio = web.HTMLAudioElement();
  final events = web.AbortController();
  bool disposed = false;
  bool _split = false;
  int _revision = 0;
  final current = <Media>[];
  final _tracks = <bool, web.HTMLTrackElement>{};

  Player._(PlayerConfiguration configuration)
    : super(configuration: configuration) {
    void on(String name, void Function() handler) => video.addEventListener(
      name,
      ((web.Event _) => handler()).toJS,
      web.AddEventListenerOptions(signal: events.signal),
    );
    video.style
      ..width = '100%'
      ..height = '100%'
      ..pointerEvents = 'none';
    void frameReady() {
      if (video.videoWidth > 0 && !_firstFrame.isCompleted) {
        _firstFrame.complete();
      }
    }

    on('loadeddata', frameReady);
    on('playing', () {
      if (current.isEmpty || video.paused) return;
      frameReady();
      bufferingController.add(state.buffering = false);
      playingController.add(state.playing = true);
      if (_split && audio.paused) _startAudio();
    });
    on('waiting', () {
      if (current.isEmpty || video.paused) return;
      bufferingController.add(state.buffering = true);
      if (_split) audio.pause();
    });
    on('pause', () {
      if (!video.paused) return;
      audio.pause();
      playingController.add(state.playing = false);
    });
    on('ended', () {
      if (!video.ended || current.isEmpty) return;
      audio.pause();
      completedController.add(state.completed = true);
    });
    void reportPosition() {
      if (current.isEmpty || video.readyState == 0) return;
      final seconds = video.currentTime;
      positionController.add(state.position = _time(seconds));
      if (_split && (audio.currentTime - seconds).abs() > 0.3) {
        audio.currentTime = seconds;
      }
    }

    // A paused video can sit at zero indefinitely without a timeupdate.
    // Report the browser timeline as soon as its metadata is available.
    on('loadedmetadata', reportPosition);
    on('timeupdate', reportPosition);
    on(
      'durationchange',
      () => durationController.add(state.duration = _time(video.duration)),
    );
    on('progress', () {
      final ranges = video.buffered;
      if (ranges.length > 0) {
        bufferController.add(
          state.buffer = _time(ranges.end(ranges.length - 1)),
        );
      }
    });
    on('resize', () {
      final w = state.width = video.videoWidth;
      final h = state.height = video.videoHeight;
      videoParamsController.add(
        state.videoParams = VideoParams(w: w, h: h, dw: w, dh: h),
      );
      sizeController.add((w, h));
    });
    on(
      'error',
      () => errorController.add(video.error?.message ?? '浏览器无法播放此媒体'),
    );
    completer.complete();
  }

  static Duration _time(double seconds) => seconds.isFinite
      ? Duration(milliseconds: (seconds * 1000).round())
      : Duration.zero;

  Future<void> _startAudio() async {
    final revision = _revision;
    try {
      await audio.play().toDart;
    } catch (error) {
      if (revision == _revision && !disposed && _split && !video.paused) {
        errorController.add(error.toString());
      }
    }
  }

  @override
  Future<void> open(Playable playable, {bool play = true}) async {
    final media = switch (playable) {
      Media() => playable,
      Playlist() => playable.medias[playable.index],
    };
    if (disposed) throw StateError('Player is disposed');
    _reset(replacing: true);
    final revision = _revision;
    current.add(media);
    playlistController.add(state.playlist = Playlist([media]));
    final separateAudio = media.extras?['audio'];
    _split = separateAudio != null;
    if (separateAudio != null) audio.src = BrowserRelay.media(separateAudio);
    video.src = BrowserRelay.media(media.uri);
    if (media.start case final start?) await seek(start);
    if (play && revision == _revision) await this.play();
  }

  @override
  Future<void> play() async {
    final revision = _revision;
    try {
      await Future.wait([
        video.play().toDart,
        if (_split) audio.play().toDart,
      ], eagerError: true);
    } catch (_) {
      if (revision != _revision || disposed) return;
      await pause();
      rethrow;
    }
  }

  @override
  Future<void> pause() async {
    video.pause();
    audio.pause();
  }

  @override
  Future<void> playOrPause() => video.paused ? play() : pause();
  @override
  Future<void> stop() async => _reset(replacing: false);

  void _reset({required bool replacing}) {
    _revision++;
    _split = false;
    video.pause();
    audio.pause();
    // An internal retry keeps the user's track selection. The subtitle
    // session explicitly restores or replaces both tracks for a new part.
    if (!replacing) {
      for (final track in _tracks.values) {
        track.track.oncuechange = null;
        track.remove();
      }
      _tracks.clear();
      playlistController.add(state.playlist = const Playlist([]));
    }
    if (_firstFrame.isCompleted) _firstFrame = Completer<void>();
    for (final element in <web.HTMLMediaElement>[video, audio]) {
      element
        ..removeAttribute('src')
        ..load();
    }
    current.clear();
    state
      ..width = 0
      ..height = 0;
    videoParamsController.add(state.videoParams = const VideoParams());
    sizeController.add((0, 0));
    playingController.add(state.playing = false);
    bufferingController.add(state.buffering = false);
    subtitleController.add(state.subtitle = const Subtitle.raw());
    durationController.add(state.duration = Duration.zero);
    completedController.add(state.completed = false);
    positionController.add(state.position = Duration.zero);
    bufferController.add(state.buffer = Duration.zero);
  }

  @override
  Future<void> seek(Duration duration) async {
    video.currentTime = duration.inMilliseconds / 1000;
    if (_split) audio.currentTime = video.currentTime;
  }

  @override
  Future<void> setRate(double rate) async {
    video.defaultPlaybackRate = audio.defaultPlaybackRate = rate;
    video.playbackRate = audio.playbackRate = state.rate = rate;
  }

  @override
  Future<void> setVolume(double volume) async {
    state.volume = volume;
    video.volume = audio.volume = (volume / 100).clamp(0.0, 1.0);
  }

  @override
  Future<void> setSubtitleTrack(SubtitleTrack track) => _subtitle(track, false);
  @override
  Future<void> setSecondarySubtitleTrack(SubtitleTrack track) =>
      _subtitle(track, true);
  Future<void> _subtitle(SubtitleTrack track, bool secondary) async {
    final old = _tracks.remove(secondary);
    if (old != null) {
      old.track.oncuechange = null;
      old.remove();
    }
    void update(String value) {
      subtitleController.add(
        state.subtitle = secondary
            ? state.subtitle.copyWith(second: value)
            : state.subtitle.copyWith(first: value),
      );
    }

    update('');
    if (!track.uri) return;
    final element = web.HTMLTrackElement()
      ..kind = 'subtitles'
      ..src = track.id.startsWith('memory://')
          ? Uri.dataFromString(
              track.id.substring('memory://'.length),
              mimeType: 'text/vtt',
              encoding: utf8,
              base64: true,
            ).toString()
          : BrowserRelay.media(track.id);
    video.appendChild(element);
    _tracks[secondary] = element;
    element.track.mode = 'hidden';
    element.track.oncuechange = ((web.Event _) {
      final cues = element.track.activeCues;
      if (!disposed && current.isNotEmpty && _tracks[secondary] == element) {
        update(
          cues == null
              ? ''
              : [
                  for (var i = 0; i < cues.length; i++)
                    (cues[i] as web.VTTCue).text,
                ].join('\n'),
        );
      }
    }).toJS;
  }

  @override
  Future<ui.Image?> screenshot() async {
    if (video.videoWidth == 0) return null;
    final canvas = web.HTMLCanvasElement()
      ..width = video.videoWidth
      ..height = video.videoHeight;
    (canvas.getContext('2d') as web.CanvasRenderingContext2D).drawImage(
      video,
      0,
      0,
    );
    final codec = await ui.instantiateImageCodec(
      base64Decode(canvas.toDataURL().split(',').last),
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  void setMediaHeader({
    String? userAgent,
    String? referer,
    Map<String, String>? headers,
  }) {}
  String getProperty(String key) => switch (key) {
    'volume' => state.volume.toString(),
    'current-vo' => 'HTMLVideoElement',
    _ => '',
  };
  void setProperty(String key, String value) {
    if (key == 'video-rotate') {
      video.style.transform = 'rotate(${int.tryParse(value) ?? 0}deg)';
    }
  }

  Future<void> command(List<String> args) async {}
  @override
  Future<void> dispose() async {
    if (disposed) return;
    disposed = true;
    events.abort();
    await stop();
    video.remove();
    await super.dispose();
  }
}

abstract final class MediaKit {
  static void ensureInitialized() {}
}
