import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/http/transport/retry_after.dart';

void main() {
  test('Retry-After accepts seconds or a relative HTTP date and ignores invalid or ambiguous fields', () {
    Duration? parse(List<String> value) => Headers.fromMap({
      'Retry-After': value,
      'date': ['Wed, 01 Jan 2025 00:00:05 GMT'],
    }).retryAfter;
    expect(parse(['90']), const Duration(seconds: 90));
    expect(
      parse(['Wed, 01 Jan 2025 00:01:05 GMT']),
      const Duration(minutes: 1),
    );
    expect(parse(['Wed, 01 Jan 2025 00:00:01 GMT']), isNull);
    expect(parse(['0']), Duration.zero);
    for (final value in [
      'none',
      '-1',
      '1.2',
      '+23',
      '999999999999999999999',
      '',
    ]) {
      expect(parse([value]), isNull);
    }
    expect(parse(['1', '22']), isNull);
    expect(Headers().retryAfter, isNull);
  });
}
