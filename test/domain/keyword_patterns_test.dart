import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/keyword_patterns.dart';

void main() {
  test(
    'legacy lists and structured alternations keep their original meaning',
    () {
      expect(KeywordPatterns.parse('  first | second | '), ['first', 'second']);
      expect(KeywordPatterns.parse(r'^(one|two)$'), [r'^(one|two)$']);
      expect(KeywordPatterns.parse('first|second\nthird\n\n '), [
        'first|second',
        'third',
      ]);
      expect(KeywordPatterns.parse(''), isEmpty);
    },
  );
  test(
    'invalid lines cannot disable valid independent case-insensitive patterns',
    () {
      final patterns = KeywordPatterns.compile('^abc\n[bad\n中文');
      expect(patterns, hasLength(2));
      expect(patterns.hasMatch('ABCd'), isTrue);
      expect(patterns.hasMatch('甲中文乙'), isTrue);
      expect(patterns.hasMatch('_abc'), isFalse);
      expect(KeywordPatterns.isValid('[bad'), isFalse);
      expect(KeywordPatterns.isValid(r'(x|y)$'), isTrue);
      expect(patterns.clear, throwsUnsupportedError);
    },
  );
}
