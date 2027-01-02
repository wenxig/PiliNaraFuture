import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/playback/audio_filters.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

class _Player extends Fake implements Player {
  final writes = <String>[];
  final gains = <double>[];
  Completer<void>? gate;
  @override
  void setProperty(String property, String value) {
    writes.add(value);
    if (writes.length == 1) throw StateError('not ready');
  }

  @override
  Future<void> setVolume(double volume, {bool synchronized = true}) async {
    gains.add(volume);
    await gate?.future;
  }
}

void main() {
  late Settings settings;
  setUp(() async {
    final boxes = LocalBoxes()
      ..setting = await Hive.openBox('gain', bytes: Uint8List(0));
    settings = Settings(boxes);
    await settings.writeAll([
      K.audioNormalization.to(AudioNormalization.dynaudnormCode),
      K.loudnessTarget.to(-16),
      K.loudnessStrength.to(50),
    ]);
  });
  tearDown(Hive.close);
  test(
    'queued gain commands stop when the decoder changes or closes',
    () async {
      final original = _Player();
      final next = _Player();
      var active = original;
      final filters = AudioFilters(settings, decoder: () => active);
      final gate = original.gate = Completer<void>();
      final initial = filters.setVolume(1.2);
      final pending = filters.setVolume(0.5);
      active = next;
      gate.complete();
      await initial;
      await pending;
      expect(original.gains, [100]);
      expect(original.writes, isEmpty);
      expect(next.gains, isEmpty);
      await filters.setVolume(.6);
      expect(next.gains, [60]);
      filters.close();
      expect(filters.setVolume(1), isNull);
      expect(next.gains, [60]);
    },
  );
  test(
    'retry the full filter chain after a failed write, then reuse it',
    () async {
      final player = _Player();
      final filters = AudioFilters(settings, decoder: () => player);
      addTearDown(filters.close);
      for (var i = 0; i < 3; i++) {
        await filters.setVolume(1.5);
      }
      expect(player.gains, [100, 100, 100]);
      expect(player.writes, hasLength(2));
      expect(player.writes.first, isNotEmpty);
      expect(player.writes.last, player.writes.first);
    },
  );
}
