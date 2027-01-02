import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/performance/phone_scenario.dart';

void main() {
  late Directory cache;
  late File input;
  setUp(() {
    cache = Directory.systemTemp.createTempSync('phone-scenario-');
    input = File.fromUri(cache.uri.resolve(PhoneScenario.selection));
    addTearDown(() => cache.delete(recursive: true));
  });

  test(
    'consume exactly once and keep task parameters out of filenames',
    () async {
      for (final task in PhoneScenario.values) {
        await input.writeAsString('${task.name}\n');
        expect(await PhoneScenario.consume(cache), task);
        expect(input.existsSync(), isFalse);
        await expectLater(PhoneScenario.consume(cache), throwsFormatException);
      }
      expect(PhoneScenario.cold.video, (rounds: 1, leadMs: 0, settleEvery: 0));
      expect(PhoneScenario.early.video, (
        rounds: 1,
        leadMs: 3500,
        settleEvery: 0,
      ));
      expect(PhoneScenario.cycle.video, (
        rounds: 5,
        leadMs: 3500,
        settleEvery: 5,
      ));
      expect(PhoneScenario.soak.video, (
        rounds: 30,
        leadMs: 3500,
        settleEvery: 5,
      ));
      expect(PhoneScenario.verify.video, isNull);
      expect(PhoneScenario.scrub.video, isNull);
      expect(PhoneScenario.scroll.video, isNull);
    },
  );
  test('missing, unknown or oversized choices never start video', () async {
    await expectLater(PhoneScenario.consume(cache), throwsFormatException);
    for (final value in [
      '../verify',
      'early?rounds=10',
      'video',
      '',
      'soak' * 9,
    ]) {
      await input.writeAsString(value);
      await expectLater(
        PhoneScenario.consume(cache),
        throwsA(anyOf(isA<ArgumentError>(), isA<FormatException>())),
      );
      expect(await input.readAsString(), value);
    }
  });
}
