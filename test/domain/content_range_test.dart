import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/domain/content_range.dart';

void main() {
  group('parseContentRange', () {
    test('parses bytes a-b/total', () {
      final cr = parseContentRange('bytes 0-1011/2097152');
      expect(cr, isNotNull);
      expect(cr!.start, 0);
      expect(cr.end, 1011);
      expect(cr.total, 2097152);
    });

    test('case-insensitive with surrounding whitespace', () {
      expect(parseContentRange('  BYTES 5-9/100 ')!.total, 100);
    });

    test('wildcard total', () {
      final cr = parseContentRange('bytes 0-9/*');
      expect(cr, isNotNull);
      expect(cr!.total, isNull);
      expect(cr.end, 9);
    });

    test('total <= end is invalid', () {
      expect(parseContentRange('bytes 0-9/9'), isNull);
      expect(parseContentRange('bytes 0-9/5'), isNull);
    });

    test('garbage is null', () {
      expect(parseContentRange(null), isNull);
      expect(parseContentRange(''), isNull);
      expect(parseContentRange('bytes 0-'), isNull);
      expect(parseContentRange('bytes -5/10'), isNull);
      expect(parseContentRange('bytes 10-0/100'), isNull);
      expect(parseContentRange('items 0-9/100'), isNull);
    });
  });
  test('oversized integers do not escape the parser', () {
    final huge = '9' * 100;
    expect(parseContentRange('bytes $huge-$huge/*'), isNull);
    expect(parseContentRange('bytes 0-1/$huge'), isNull);
    expect(parseUnsatisfiedLength('bytes */$huge'), isNull);
  });
  test('416 requires an explicit representation length', () {
    expect(parseUnsatisfiedLength(' Bytes */500 '), 500);
    expect(parseUnsatisfiedLength('bytes */0'), 0);
    for (final input in [
      null,
      'bytes */*',
      'bytes 0-4/5',
      'items */12',
      'bytes */-1',
    ]) {
      expect(parseUnsatisfiedLength(input), isNull);
    }
  });
}
