import 'dart:async';

import 'package:pilinarafuture/features/shorts/application/playback.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/playback/session.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/media.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/output.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/video.dart';
import 'package:pilinarafuture/settings/playback.dart';
import 'package:pilinarafuture/settings/settings.dart';

/// Owns the video texture, player, bullet comments and their subscriptions.
/// Creation commits only after open succeeds. Every other exit closes the player.
final class ClipOutput {
  ClipOutput._(this.player, this.screen, this.comments, this.duration);
  final Player player;
  final VideoController screen;
  final PlPlayerController comments;
  final Duration duration;
  final _listeners = <StreamSubscription<dynamic>>[];
  bool _closed = false;
  final _loop = Stopwatch();
  bool _looping = false;

  static Future<ClipOutput?> open(
    ClipMedia media,
    SourceLoad load, {
    required bool Function() muted,
    required void Function(Duration) position,
  }) async {
    final player = await Player.create();
    ClipOutput? prepared;
    var adopted = false;
    try {
      if (!load.current) return null;
      final screen = await attachVideoOutput(
        player,
        decoder: prefs.secondaryVideoDecoder,
      );
      if (!load.current) return null;
      player.setMediaHeader(
        userAgent: BrowserUa.pc,
        referer: HttpString.baseUrl,
      );
      await player.openMedia(playbackMedia(media.tracks), play: false);
      if (!load.current) return null;
      final silent = muted();
      if (silent) await player.setVolume(0);
      if (!load.current) return null;
      if (load.autoplay) await player.play();
      if (!load.current) return null;
      if (silent != muted()) await player.setVolume(muted() ? 0 : 100);
      if (!load.current) return null;
      final duration = media.duration > Duration.zero
          ? media.duration
          : player.state.duration;
      final dm = PlPlayerController.forShorts(player, media.cid, duration);
      final output = ClipOutput._(player, screen, dm, duration);
      prepared = output;
      output._listen(position);
      adopted = true;
      return output;
    } finally {
      if (!adopted) {
        if (prepared != null) {
          await prepared.close();
        } else {
          await player.dispose();
        }
      }
    }
  }

  void _listen(void Function(Duration) position) {
    _listeners.add(
      player.stream.playing.listen((playing) {
        if (!_closed) comments.syncShortsPlaying(playing);
      }),
    );
    _listeners.add(
      player.stream.position.listen((value) {
        if (_closed) return;
        position(value);
        comments.syncShortsPosition(value);
      }),
    );
    _listeners.add(
      player.stream.completed.listen((done) {
        if (done && !_closed) _restart();
      }),
    );
  }

  Future<void> _restart() async {
    if (_looping ||
        (_loop.isRunning && _loop.elapsed < const Duration(seconds: 1))) {
      return;
    }
    _looping = true;
    _loop
      ..reset()
      ..start();
    try {
      await _seek(Duration.zero);
      if (!_closed && _playing) await player.play();
    } catch (_) {
      // The user can retry playback after a failed loop.
    } finally {
      _looping = false;
    }
  }

  bool _playing = true;
  Future<void> _command(Future<void> Function() task) async {
    if (_closed) return;
    try {
      await task();
    } catch (_) {
      // A platform can reject an in-flight command while detaching.
    }
  }

  Future<void> setPlaying(bool value) {
    _playing = value;
    return _command(value ? player.play : player.pause);
  }

  Future<void> setMuted(bool muted) =>
      _command(() => player.setVolume(muted ? 0 : 100));
  Future<void> setFast(bool fast) => _command(() {
    final rate = fast ? 2.0 : 1.0;
    comments.syncDanmakuSpeed(rate);
    return player.setRate(rate);
  });
  Future<void> _seek(Duration target) => comments.danmakuClock.seek(
    target,
    player.seekMedia,
    () => player.state.position.inMilliseconds,
  );
  Future<void> seek(Duration target) => _command(() => _seek(target));

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    _loop.stop();
    try {
      final cancelled = Future.wait([
        for (final sub in _listeners) sub.cancel(),
      ]);
      _listeners.clear();
      comments.detachShorts();
      await cancelled;
    } finally {
      await player.dispose();
    }
  }
}
