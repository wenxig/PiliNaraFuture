import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

void main() {
  test(
    'malformed backup keeps valid preferences and replaces invalid rules',
    () {
      for (final bad in [
        [1, 'image', 'text'],
        ['text', 'text', 'username'],
        ['text', 'username', 'future-stage'],
        ['text', 'image'],
        'text',
        null,
      ]) {
        final policy = ReviewPolicy.read({
          'enabled': false,
          'baselineDate': '2022-02-29',
          'imageThreshold': -1,
          'textLowThreshold': 72,
          'textHighThreshold': 72,
          'customRules': bad,
          'preset': '自定义',
          'logging': 'yes',
          'unrelated': 'data',
        });
        expect(policy.enabled, isFalse);
        expect(policy.baseline, isNull);
        expect(policy.values['baselineDate'], '2026-09-01');
        expect(policy.preset, ReviewPreset.custom);
        expect(policy.stages, ReviewPreset.senderFirst.stages);
        expect(policy.values.containsKey('unrelated'), isFalse);
        expect(
          (policy.low, policy.high, policy.image, policy.logging),
          (50, 75, 50, true),
        );
      }
    },
  );
  test('presets keep their stored labels, order and default thresholds', () {
    final input = ['image', 'text', 'username'];
    final policy = ReviewPolicy.read({
      'customRules': input,
      'preset': '自定义',
      'baselineDate': '2024-02-29',
    });
    input.clear();
    expect(policy.stages, [
      ReviewStage.image,
      ReviewStage.text,
      ReviewStage.username,
    ]);
    expect(
      policy.baseline,
      DateTime(2024, 2, 29).millisecondsSinceEpoch ~/ 1000,
    );
    expect(policy.values.clear, throwsUnsupportedError);
    expect(policy.stages.clear, throwsUnsupportedError);
    expect(
      (policy.values['customRules'] as List).clear,
      throwsUnsupportedError,
    );
    for (final preset in ReviewPreset.values) {
      final next = policy.select(preset);
      expect(next.values['preset'], preset.key);
      expect(next.sameSettings(ReviewPolicy.read(next.values)), isTrue);
      expect(
        next.stages,
        preset == ReviewPreset.custom ? policy.custom : preset.stages,
      );
      expect(next.high, [73, 65, 75, 73, 75][preset.index]);
    }
    expect(ReviewPolicy.read(null).values, ReviewPolicy.defaults);
  });
}
