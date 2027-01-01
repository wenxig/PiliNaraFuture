import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/sound.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  testWidgets(
    'audio filter observation applies complete values once and ignores unrelated changes and released sessions',
    (tester) async {
      final boxes = LocalBoxes()
        ..setting = await Hive.openBox('test-sound', bytes: Uint8List(0));
      addTearDown(Hive.close);
      final settings = Settings(boxes);
      final applied = <SoundFilters>[];
      final detach = settings.observeFilters(applied.add);
      expect(applied, isEmpty);
      await settings.writeAll([
        K.audioNormalization.to('2'),
        K.loudnessTarget.to(-23),
        K.loudnessStrength.to(85),
        K.fallbackNormalization.to('1'),
      ]);
      await tester.pump();
      expect(applied, [
        (config: '2', targetLufs: -23, strength: 85, fallback: '1'),
      ]);
      await settings.write(K.loudnessTarget.to(-30));
      await tester.pump();
      expect(applied.last.targetLufs, -24);
      await settings.write(K.loudnessTarget.to(-40));
      await settings.write(K.desktopVolume.to(.5));
      await tester.pump();
      expect(applied, hasLength(2));
      detach();
      detach();
      await settings.write(K.loudnessTarget.to(-20));
      await tester.pump();
      expect(applied, hasLength(2));
    },
  );
}
