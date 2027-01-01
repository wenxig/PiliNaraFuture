import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/json_fields.dart';

void main() {
  int id(Map<String, dynamic> item) => item['id'] as int;

  test('optional object fields distinguish null, empty lists and ordered duplicates', () {
    final record = <String, dynamic>{
      'current': {'id': 42},
      'empty': <Object?>[],
      'items': [
        {'id': 2},
        {'id': 1},
        {'id': 2},
      ],
      'none': null,
    };
    expect(record.object('missing', id), isNull);
    expect(record.object('none', id), isNull);
    expect(record.objects('missing', id), isNull);
    expect(record.objects('none', id), isNull);
    expect(record.object('current', id), 42);
    expect(record.objects('empty', id), isEmpty);
    final list = record.objects('items', id)!;
    expect(list, [2, 1, 2]);
    list.add(4);
    expect((record['items'] as List<Object?>), hasLength(3));
  });

  test('invalid nested data does not leak or produce a partial result', () {
    final record = <String, dynamic>{
      'item': 'private',
      'list': [
        {'id': 1},
        'private',
      ],
    };
    final malformed = throwsA(
      isA<FormatException>().having(
        (e) => e.toString(),
        'error',
        isNot(contains('private')),
      ),
    );
    expect(() => record.object('item', id), malformed);
    expect(() => record.objects('item', id), malformed);
    expect(() => record.objects('list', id), malformed);
    expect(
      () => record.objects('list', (_) => throw StateError('decode')),
      throwsStateError,
    );
  });
}
