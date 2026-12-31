import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/models/video/play/url.dart' show Volume;
import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    show Player;

mixin AudioNormalizationMixin {
  Player? _afPlayer;
  String? _lastBoostAf;
  bool _filterWriteFailed = false;
  double _volumeFactor = 1.0;
  Future<void> _volumeUpdate = Future.value();

  /// 将当前的「音量均衡配置 + 超过 100% 的防削波增益」合成为同一条 `af` 滤镜下发，
  /// 避免调整音量与调节音量均衡互相覆盖。
  void applyCombinedAudioFilters(
    Player? player, {
    required String config,
    required int targetLufs,
    required int strength,
    Volume? volume,
    required String fallbackConfig,
    bool isLive = false,
  }) {
    if (player == null) return;
    _afPlayer = player;
    _lastBoostAf = AudioNormalization.buildVolumeBoostFilter(_volumeFactor);
    final nextAf = AudioNormalization.buildMpvAfFilter(
      config: config,
      targetLufs: targetLufs,
      strength: strength,
      volume: volume,
      fallbackConfig: fallbackConfig,
      isLive: isLive,
      volumeFactor: _volumeFactor,
    );
    try {
      player.setProperty('af', nextAf);
      _filterWriteFailed = false;
    } catch (_) {
      // 保留完整的均衡链。下一次调音量时即便增益相同也要重新下发。
      _filterWriteFailed = true;
    }
  }

  /// 上游防削波音量控制（[volume] 为线性倍数，1.0 即 100%）：
  /// mpv `volume` 恒 <= 100，>100% 的增益安全合入 `af` 尾部，绝不破坏已激活的音量均衡链。
  Future<void>? setVolumeCapped(
    Player? player,
    double volume, {
    required VoidCallback reapplyFilters,
  }) {
    assert(volume >= 0);
    if (player == null) return null;
    final previous = _volumeUpdate;
    return _volumeUpdate = () async {
      try {
        await previous;
      } catch (_) {}
      if (!identical(_afPlayer, player)) {
        _afPlayer = player;
        _lastBoostAf = null;
      }
      _volumeFactor = volume;
      final nextBoostAf = AudioNormalization.buildVolumeBoostFilter(volume);
      final boostChanged = _filterWriteFailed || _lastBoostAf != nextBoostAf;
      await player.setVolume(volume <= 1 ? volume * 100 : 100);
      if (boostChanged) reapplyFilters();
    }();
  }
}
