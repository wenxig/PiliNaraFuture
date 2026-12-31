import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/platform/android_pip.dart';

void main() {
  test('both inclusive Android limits are preserved in either orientation', () {
    for (final (w, h) in [(239, 100), (1080, 1920), (41, 41), (100, 239)]) {
      expect(androidPipSize(w, h), (w, h));
    }
  });
  test(
    'an out-of-range, missing or invalid pair always has a safe fallback',
    () {
      expect(androidPipSize(240, 100), (16, 9));
      expect(androidPipSize(100, 240), (9, 16));
      for (final (w, h) in [(null, 900), (1440, null), (0, 0), (-1, 720)]) {
        expect(androidPipSize(w, h), (16, 9));
      }
    },
  );
}
