import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/loudness_sheet.dart';
import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/pages/setting/pages/loudness_setting.dart';
import 'package:pilinarafuture/playback/audio_filters.dart';
import 'package:pilinarafuture/playback/loudness.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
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
      final controls = LoudnessControl(
        settings,
        onFilters: () => applied.add(settings.filters),
      );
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
      controls
        ..close()
        ..close();
      await settings.write(K.loudnessTarget.to(-20));
      await tester.pump();
      expect(applied, hasLength(2));
    },
  );

  testWidgets(
    'a saved fallback survives player reset and a disabled filter remembers its custom configuration',
    (tester) async {
      final boxes = LocalBoxes()
        ..setting = await Hive.openBox('sound-control', bytes: Uint8List(0));
      addTearDown(Hive.close);
      final settings = Settings(boxes);
      var changes = 0;
      final control = LoudnessControl(settings, onFilters: () => changes++);
      addTearDown(control.close);
      expect(control.isDefault, isTrue);
      control
        ..select('  lavfi=[loudnorm]  ')
        ..select('1', fallback: true)
        ..show(false)
        ..toggle(false);
      expect(control.preferred, 'lavfi=[loudnorm]');
      expect(control.enabled, isFalse);
      control.toggle();
      expect(control.filters.config, 'lavfi=[loudnorm]');
      expect(control.filters.fallback, '1');
      expect(changes, 4);
      await tester.pump();
      expect(changes, 4);
      control.reset();
      expect(control.isDefault, isTrue);
      expect(control.filters.fallback, '1');
      control
        ..toggle(false)
        ..change(.target, -60)
        ..change(.strength, 83)
        ..change(.strength, double.nan);
      expect(control.filters, (
        config: 'bewly',
        targetLufs: -24,
        strength: 85,
        fallback: '1',
      ));
      expect(settings.stored(K.loudnessStrength), 85);
      control.reset(includeFallback: true);
      expect(settings.filters.fallback, AudioNormalization.disableCode);
      expect(settings.stored(K.loudnessStrength), isNull);
      expect(control.isDefault, isTrue);
      control
        ..close()
        ..change(.target, -22)
        ..reset();
      expect(settings.stored(K.loudnessTarget), isNull);
    },
  );
  testWidgets(
    'the player and full settings share limits, preview, fallback and reduced motion',
    (tester) async {
      final boxes = LocalBoxes()
        ..setting = await Hive.openBox('sound-ui', bytes: Uint8List(0));
      addTearDown(Hive.close);
      final settings = Settings(boxes);
      final player = _Playback();
      final sound = AudioFilters(settings, decoder: () => player);
      addTearDown(sound.close);
      final target = find.byKey(const ValueKey(LoudnessParameter.target));
      final strength = find.byKey(const ValueKey(LoudnessParameter.strength));
      Future<void> draw(Widget child, {bool reduced = false}) =>
          tester.pumpWidget(
            MaterialApp(
              home: MediaQuery(
                data: MediaQueryData(
                  disableAnimations: reduced,
                  textScaler: const TextScaler.linear(1.35),
                ),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(width: 330, child: child),
                ),
              ),
            ),
          );
      final sheet = Scaffold(
        body: LoudnessSheet(sound: sound, openSettings: () {}),
      );
      await draw(sheet);
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(target).divisions, 10);
      final untouched = settings.loudnessStrength;
      tester.widget<Slider>(target).onChanged!(-20);
      await tester.pumpAndSettle();
      expect(settings.loudnessTarget, -20);
      expect(player.writes, hasLength(1));
      expect(untouched, settings.loudnessStrength);
      expect(tester.widget<Slider>(strength).divisions, 20);
      await draw(
        LoudnessSettingPage(settings: settings, active: () => sound),
        reduced: true,
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(target, 120);
      expect(tester.widget<Slider>(target).label, '-20 LUFS');
      await tester.scrollUntilVisible(strength, 120);
      tester.widget<Slider>(strength).onChanged!(90);
      expect(sound.loudness.filters.strength, 90);
      await tester.pumpAndSettle();
      expect(settings.loudnessStrength, 90);
      expect(player.writes, hasLength(2));
      sound.loudness.select('2');
      await tester.pumpAndSettle();
      expect(target, findsNothing);
      expect(strength, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}

class _Playback extends Fake implements Player {
  final writes = <String>[];
  @override
  void setProperty(String property, String value) => writes.add(value);
}
