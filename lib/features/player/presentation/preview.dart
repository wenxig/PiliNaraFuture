import 'dart:async';

import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/features/player/application/preview.dart';
import 'package:pilinarafuture/features/player/presentation/first_frame.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/http/network_proxy.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/output.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/video.dart';
import 'package:pilinarafuture/settings/playback.dart';
import 'package:pilinarafuture/settings/settings.dart';

/// The cover and Live Photo gallery share the same background behavior and
/// decoder ownership. The gallery can keep one output through adjacent clips.
final class VideoPreview {
  VideoPreview({
    required void Function(VideoController?) publish,
    bool loop = false,
    bool muted = false,
  }) {
    _session = PreviewSession<VideoController>(
      create: () => _PreviewPlayer.create(loop),
      publish: (output) {
        _frame?.dispose();
        _frame = null;
        if (output == null) {
          publish(null);
          return;
        }
        final frame = _frame = FirstFrame();
        frame.addListener(() {
          if (!identical(_frame, frame)) return;
          if (frame.rendered) {
            publish(output);
            return;
          }
          // Detach after the notifier has finished calling all listeners.
          scheduleMicrotask(() {
            if (identical(_frame, frame)) show(null);
          });
        });
        frame.attach(output, () => identical(_frame, frame));
      },
      muted: muted,
      foreground:
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
    );
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) =>
          unawaited(_session.setForeground(state == AppLifecycleState.resumed)),
    );
  }
  late final PreviewSession<VideoController> _session;
  FirstFrame? _frame;
  late final AppLifecycleListener _lifecycle;

  void show(String? url) => unawaited(_session.select(url));
  void mute(bool value) => unawaited(_session.setMuted(value));
  void dispose() {
    _lifecycle.dispose();
    _frame?.dispose();
    _frame = null;
    unawaited(_session.close());
  }
}

final class _PreviewPlayer implements PreviewPlayer<VideoController> {
  _PreviewPlayer(this._player, this.surface);
  final Player _player;
  @override
  final VideoController surface;

  static Future<_PreviewPlayer> create(bool loop) async {
    final player = await Player.create();
    try {
      final surface = await attachVideoOutput(
        player,
        decoder: prefs.secondaryVideoDecoder,
      );
      if (loop) {
        player
          ..setMediaHeader(referer: HttpString.baseUrl)
          ..setProperty('loop-file', 'inf');
      }
      return _PreviewPlayer(player, surface);
    } catch (_) {
      await player.dispose();
      rethrow;
    }
  }

  @override
  Future<void> openPaused(String url) => _player.openMedia(
    Media(url, extras: NetworkProxy.mediaOptions(url)),
    play: false,
  );
  @override
  Future<void> play() => _player.play();
  @override
  Future<void> pause() => _player.pause();
  @override
  Future<void> mute(bool muted) => _player.setVolume(muted ? 0 : 100);
  @override
  Future<void> dispose() => _player.dispose();
}
