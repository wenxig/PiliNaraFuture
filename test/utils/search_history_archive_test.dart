import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/utils/config_archive.dart';

void main() {
  test('读取两种搜索记录格式，拒绝不相关的 JSON', () {
    expect(
      ConfigArchive.decodeSearch({
        'historyWord': {
          'cacheList': ['番剧'],
        },
      }),
      ['番剧'],
    );
    expect(ConfigArchive.decodeSearch(['游戏']), ['游戏']);
    expect(ConfigArchive.decodeSearch({'historyWord': {}}), isEmpty);
    expect(
      () => ConfigArchive.decodeSearch({'setting': {}}),
      throwsFormatException,
    );
  });
}
