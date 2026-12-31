import 'package:pilinarafuture/playback/audio_filters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';

class _Filters with AudioNormalizationMixin {}

class _Player extends Fake implements Player {
  final writes = <String>[];
  @override
  void setProperty(String property, String value) {
    writes.add(value);
    if (writes.length == 1) throw StateError('not ready');
  }

  @override
  Future<void> setVolume(double volume, {bool synchronized = true}) async {}
}

void main() {
  test(
    'retry the full filter chain after a failed write, then reuse it',
    () async {
      final player = _Player();
      final filters = _Filters();
      void apply() => filters.applyCombinedAudioFilters(
        player,
        config: AudioNormalization.dynaudnormCode,
        targetLufs: -16,
        strength: 50,
        fallbackConfig: AudioNormalization.disableCode,
      );
      for (var i = 0; i < 3; i++) {
        await filters.setVolumeCapped(player, 1.5, reapplyFilters: apply);
      }
      expect(player.writes, hasLength(2));
      expect(player.writes.first, isNotEmpty);
      expect(player.writes.last, player.writes.first);
    },
  );
}
