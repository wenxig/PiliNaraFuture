import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/features/search/data/history.dart';

void main() {
  test(
    'privacy, import, deletion and two views share immutable snapshots',
    () async {
      final box = await Hive.openBox<dynamic>('history', bytes: Uint8List(0));
      addTearDown(Hive.close);
      final history = SearchHistory(box);
      final first = <List<String>>[], second = <List<String>>[];
      final a = history.changes.listen(first.add);
      final b = history.changes.listen(second.add);
      addTearDown(a.cancel);
      addTearDown(b.cancel);
      await history.record('private', enabled: false);
      expect(history.words, isEmpty);
      await history.restore(['one', 'two']);
      await history.record('two', enabled: true);
      await history.record('two', enabled: true);
      expect(jsonDecode(history.exportList()), ['two', 'one']);
      expect(SearchHistory.decode(jsonDecode(history.exportArchive())), [
        'two',
        'one',
      ]);
      expect(() => history.restore(['partial', 3]), throwsFormatException);
      await history.remove('two');
      await history.clear();
      await Future<void>.delayed(Duration.zero);
      expect(first, [
        ['one', 'two'],
        ['two', 'one'],
        ['one'],
        <String>[],
      ]);
      expect(second, first);
      expect(() => first.first.add('x'), throwsUnsupportedError);
      expect(history.words, isEmpty);
    },
  );

  test('读取两种搜索记录格式，拒绝不相关的 JSON', () {
    expect(
      SearchHistory.decode({
        'historyWord': {
          'cacheList': ['番剧'],
        },
      }),
      ['番剧'],
    );
    expect(SearchHistory.decode(['游戏']), ['游戏']);
    expect(SearchHistory.decode({'historyWord': <String, dynamic>{}}), isEmpty);
    expect(
      () => SearchHistory.decode({'setting': <String, dynamic>{}}),
      throwsFormatException,
    );
  });
}
