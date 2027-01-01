import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/search/domain/filter.dart';

void main() {
  test(
    'keep separate backreferences and skip only the invalid legacy term',
    () {
      final filter = SearchFilter([r'^(a)\1$', r'^(b)\1$', '['], ['(', 'zz']);
      expect(filter.accepts('ab', null), isFalse);
      expect(filter.accepts('bb', null), isTrue);
      expect(filter.accepts('aa', null), isTrue);
      expect(SearchFilter([], ['(', 'promo']).accepts('PROMO', null), isFalse);
    },
  );

  test('missing titles, missing tags and empty tags remain distinct', () {
    final terms = SearchFilter(['dart', '#music'], ['news', '#ad']);
    expect(terms.accepts(null, null), isTrue);
    expect(terms.accepts(null, []), isFalse);
    expect(terms.accepts('ordinary', null), isFalse);
    expect(terms.accepts('ordinary', ['MUSIC']), isTrue);
    expect(terms.accepts('dart news', ['MUSIC']), isFalse);
    expect(terms.accepts('dart', ['Music', 'ad']), isFalse);
    final byTags = SearchFilter(['#c++'], []);
    expect(byTags.accepts('unrelated', null), isTrue);
    expect(byTags.accepts('unrelated', []), isFalse);
    expect(byTags.accepts('unrelated', ['C++ lesson']), isTrue);
  });

  test('invalid legacy regex cannot disable literal tag rejection', () {
    final filter = SearchFilter(['('], ['[', '#news']);
    expect(filter.accepts('hello', ['News']), isFalse);
    expect(filter.accepts('hello', ['dart']), isTrue);
  });

  test('a tag source is scanned once, skipped for title-only filters', () {
    var visited = 0;
    Iterable<String> tags(String row) sync* {
      ++visited;
      yield 'music';
      yield 'ad';
    }

    const rows = ['one', 'two'];
    expect(SearchFilter(['one'], []).filter(rows, (s) => s, getTags: tags), [
      'one',
    ]);
    expect(visited, 0);
    expect(
      SearchFilter(['#music'], ['#ad']).filter(rows, (s) => s, getTags: tags),
      isEmpty,
    );
    expect(visited, 2);
  });
}
