import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/presentation/picture_sheet.dart';
import 'package:pilinarafuture/playback/picture.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  late Settings settings;
  late PlaybackPicture picture;
  final sent = <(String, String)>[];
  late bool visible;
  late int failures;
  void write(String property, String value) => sent.add((property, value));
  PlaybackPicture controls({bool temporary = false}) => PlaybackPicture(
    settings,
    temporary: temporary,
    available: () => visible,
    output: () => write,
    onFailure: () => failures++,
  );

  setUp(() async {
    final boxes = LocalBoxes()
      ..setting = await Hive.openBox('picture', bytes: Uint8List(0));
    settings = Settings(boxes);
    failures = 0;
    visible = true;
    sent.clear();
    picture = controls();
  });
  tearDown(() async {
    picture.close();
    await Hive.close();
  });

  test('legacy values keep their precision until touched and invalid inputs do not reach the decoder', () async {
    await settings.writeAll([
      K.audioDelayMs.to(117),
      K.videoBrightness.to(400),
      K.videoHue.to(-300),
    ]);
    expect(picture[.brightness], 100);
    expect(picture[.hue], -100);
    expect(picture[.delay], 117);
    picture.apply();
    expect(sent, [
      ('brightness', '100'),
      ('contrast', '0'),
      ('saturation', '0'),
      ('gamma', '0'),
      ('hue', '-100'),
      ('audio-delay', '0.117'),
    ]);
    sent.clear();
    picture
      ..change(.delay, double.nan)
      ..change(.delay, 115)
      ..change(.delay, 119)
      ..change(.delay, -1300)
      ..change(.hue, -150)
      ..change(.hue, -3.6);
    expect(sent, [
      ('audio-delay', '0.12'),
      ('audio-delay', '-1.0'),
      ('hue', '-4'),
    ]);
    expect(settings.stored(K.audioDelayMs), -1000);
    expect(settings.stored(K.videoHue), -4);
    expect(settings.stored(K.videoBrightness), 400);
    expect(settings.stored(K.videoGamma), isNull);
    expect(picture.isDefault, isFalse);
    picture.reset();
    expect(picture.isDefault, isTrue);
    expect(settings.stored(K.videoBrightness), 0);
    expect(controls().isDefault, isTrue);
  });

  test('a missing backend property does not prevent later ones, and a released sheet cannot write', () {
    visible = false;
    picture
      ..change(.contrast, -31)
      ..change(.delay, 518)
      ..apply();
    expect(sent, isEmpty);
    visible = true;
    picture.apply((name, value) {
      if (name == 'gamma') throw UnsupportedError('gamma');
      write(name, value);
    });
    expect(failures, 1);
    expect(sent, contains(('contrast', '-31')));
    expect(sent.last, ('audio-delay', '0.52'));
    sent.clear();
    picture
      ..close()
      ..change(.delay, 80)
      ..reset()
      ..apply();
    expect(sent, isEmpty);
    expect(settings.stored(K.audioDelayMs), 520);
    expect(settings.stored(K.videoContrast), -31);
  });

  test(
    'temporary sessions never read or replace persistent picture settings',
    () async {
      await settings.write(K.videoContrast.to(-9));
      final temporary = controls(temporary: true);
      expect(temporary.isDefault, isTrue);
      temporary
        ..change(.contrast, 24)
        ..change(.delay, 43)
        ..reset()
        ..close();
      expect(sent.first, ('contrast', '24'));
      expect(temporary.isDefault, isTrue);
      expect(settings.stored(K.videoContrast), -9);
      expect(settings.stored(K.audioDelayMs), isNull);
    },
  );

  testWidgets(
    'only the adjusted slider changes, reset and reduced motion stay live at compact widths',
    (tester) async {
      Future<void> draw(bool reduced) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(
                disableAnimations: reduced,
                textScaler: const TextScaler.linear(1.7),
              ),
              child: SizedBox(
                width: 280,
                child: PictureSheet(picture: picture),
              ),
            ),
          ),
        ),
      );
      await draw(false);
      final brightness = find.byKey(
        const ValueKey(PictureParameter.brightness),
      );
      final contrast = find.byKey(const ValueKey(PictureParameter.contrast));
      final unchanged = tester.widget<Slider>(contrast);
      tester.widget<Slider>(brightness).onChanged!(16);
      await tester.pump();
      expect(tester.widget<Slider>(contrast), same(unchanged));
      expect(tester.widget<Slider>(brightness).label, '+16');
      expect(sent.single, ('brightness', '16'));
      await draw(true);
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('全部重置'));
      await tester.pumpAndSettle();
      expect(tester.widget<Slider>(brightness).value, 0);
      final delay = find.byKey(const ValueKey(PictureParameter.delay));
      await tester.scrollUntilVisible(delay, 180);
      tester.widget<Slider>(delay).onChanged!(-12);
      await tester.pump();
      expect(tester.widget<Slider>(delay).label, '-10 ms');
      expect(sent.last, ('audio-delay', '-0.01'));
      expect(tester.takeException(), isNull);
    },
  );
}
