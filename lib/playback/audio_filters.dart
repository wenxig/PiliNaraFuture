import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/models/video/play/url.dart' show Volume;
import 'package:pilinarafuture/playback/loudness.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    show Player;
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

/// One filter chain per decoder, including gain above 100%. The video,
/// audio-only and live transports all use the same ordering and retry path.
final class AudioFilters {
  AudioFilters(
    Settings settings, {
    required this._decoder,
    this._live,
    this._onFailure,
  }) {
    loudness = LoudnessControl(settings, onFilters: apply);
  }

  late final LoudnessControl loudness;
  final Player? Function() _decoder;
  final bool Function()? _live;
  final void Function()? _onFailure;
  final source = signal<Volume?>(null);
  Player? _appliedTo;
  String? _lastBoost;
  double _factor = 1;
  Future<void>? _volumeUpdate;
  bool _closed = false;
  bool get _isLive => _live?.call() ?? false;

  LoudnessActiveSummary get summary {
    final settings = loudness.filters;
    return AudioNormalization.describeActiveState(
      config: settings.config,
      targetLufs: settings.targetLufs,
      strength: settings.strength,
      volume: source.value,
      fallbackConfig: settings.fallback,
      isLive: _isLive,
    );
  }

  void apply([Player? target]) {
    if (_closed) return;
    final player = target ?? _decoder();
    if (player == null) return;
    final settings = loudness.filters;
    final chain = AudioNormalization.buildMpvAfFilter(
      config: settings.config,
      targetLufs: settings.targetLufs,
      strength: settings.strength,
      volume: source.peek(),
      fallbackConfig: settings.fallback,
      isLive: _isLive,
      volumeFactor: _factor,
    );
    try {
      player.setProperty('af', chain);
      _appliedTo = player;
      _lastBoost = AudioNormalization.buildVolumeBoostFilter(_factor);
    } catch (_) {
      // Retry the whole chain on the next gain change, even at the same level.
      _appliedTo = null;
      _onFailure?.call();
    }
  }

  /// During creation [target] can be configured before it is attached.
  /// A queued user command always belongs to the decoder seen at the tap.
  Future<void>? setVolume(double factor, {Player? target}) {
    if (_closed || !factor.isFinite || factor < 0) return null;
    final player = target ?? _decoder();
    if (player == null) return null;
    final previous = _volumeUpdate;
    bool current() =>
        !_closed && (target != null || identical(_decoder(), player));
    return _volumeUpdate = () async {
      if (previous != null) {
        try {
          await previous;
        } catch (_) {
          // A failed command does not invalidate the next volume request.
        }
      }
      if (!current()) return;
      _factor = factor;
      await player.setVolume(factor <= 1 ? factor * 100 : 100);
      if (!current()) return;
      final boost = AudioNormalization.buildVolumeBoostFilter(factor);
      if (!identical(player, _appliedTo) || _lastBoost != boost) apply(player);
    }();
  }

  void close() {
    if (_closed) return;
    _closed = true;
    loudness.close();
    _appliedTo = null;
    _volumeUpdate = null;
  }
}
