import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';

typedef TransferRate = ({double bytesPerSecond, bool application});

/// One sampling clock per player. Multiple visible readouts share it, and
/// neither the clock nor a pending counter reply owns the player's lifetime.
final class PlaybackBandwidth extends ValueNotifier<TransferRate?> {
  PlaybackBandwidth(
    this._player, {
    this.readApplicationBytes,
    int Function()? elapsedUs,
  }) : _elapsedUs = elapsedUs ?? _clock(),
       super(null);

  final Player? Function() _player;
  final Future<int?> Function()? readApplicationBytes;
  final int Function() _elapsedUs;
  static int Function() _clock() {
    final watch = Stopwatch()..start();
    return () => watch.elapsedMicroseconds;
  }

  Timer? _timer;
  Object? _reading;
  (int, int)? _previous;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    if (_timer != null) return;
    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => unawaited(_poll()),
    );
    unawaited(_poll());
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners && _timer != null) {
      _stop();
      value = null;
    }
  }

  /// Invalidate the app traffic delta even if a new source reuses its decoder.
  void reset() {
    _reading = null;
    _previous = null;
    value = null;
  }

  Future<void> _poll() async {
    if (_reading != null) return;
    final player = _player();
    if (player == null || player.disposed || player.state.completed) {
      reset();
      return;
    }
    final speed = double.tryParse(
      player.propertyWhenReady('cache-speed') ?? '',
    );
    if (speed != null && speed.isFinite && speed >= 0) {
      _previous = null;
      value = (bytesPerSecond: speed, application: false);
      return;
    }
    final read = readApplicationBytes;
    if (read == null || (!player.state.playing && !player.state.buffering)) {
      reset();
      return;
    }
    final request = _reading = Object();
    int? bytes;
    try {
      bytes = await read();
    } on MissingPluginException {
      // The app traffic counter is optional.
    } on PlatformException {
      // A later poll can establish a new baseline.
    }
    if (!identical(request, _reading)) return;
    _reading = null;
    if (!identical(player, _player()) ||
        player.disposed ||
        bytes == null ||
        bytes < 0) {
      reset();
      return;
    }
    final now = _elapsedUs();
    final last = _previous;
    _previous = (bytes, now);
    if (last case (final previous, final at)
        when bytes >= previous && now > at) {
      value = (
        bytesPerSecond:
            (bytes - previous) * Duration.microsecondsPerSecond / (now - at),
        application: true,
      );
    } else {
      value = null;
    }
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
    _reading = null;
    _previous = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }
}
